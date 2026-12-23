# BLOCK EXPRESS — Partie 3 : architecture technique

[Sommaire](README.md) · [Partie 1](GDD_1_MONDE_TRAIN_ECHOS.md) ·
[Partie 2](GDD_2_GAMEPLAY_MULTIJOUEUR_MONETISATION.md) ·
[Partie 4](GDD_4_UI_PHASES_PUBLICATION.md) · [Annexe budget polygones](ANNEXE_BUDGET_POLYGONES.md) ·
[Démo coffre](demo/README.md)

## 9. Architecture technique Roblox

### 9.1 Organisation des services (Studio) et mapping dépôt

```text
ReplicatedStorage/
  Shared/                     <- src/shared  (ReplicatedStorage.Shared)
    Core/        Logger, Signal, Lifecycle, Net, RateLimiter, TableUtil, Serializer
    Config/      GameConfig, Balance, ItemDefs, BiomeDefs, CreatureDefs, RecipeDefs,
                 QuestDefs, EventDefs, ShopDefs, UIConfig
    Game/        RailPath, TrainRules, InventoryRules, HarvestRules, CraftRules, LootRules,
                 TameRules, ProgressionRules, QuestRules, CollectionRules, EventRules, GardenRules
  Remotes/                    (créé par le serveur au démarrage : Event + Function par nom)
  Assets/                     <- src/assets (modèles partagés, VFX)
  Packages/                   (Wally, optionnel)
ServerScriptService/
  Server/                     <- src/server
    Bootstrap.server.luau
    Data/        ProfileTemplate, ProfileStoreAdapter, Migrations, ReceiptStore
    Security/    RemoteGuard, Validators
    Services/    PlayerDataService, ExpeditionService, BoardingService, TrainService,
                 BiomeService, HarvestService, InventoryService, CraftingService,
                 CreatureService, BestiaryService, QuestService, DailyRewardService,
                 EventService, ChestService, SecretService, GardenService,
                 SocialService, MonetizationService
    World/       IslandBuilder, RailBuilder, EnvironmentController, SpawnManager
    Train/       TrainAssembler, TrainMotion, CarEffects
  ServerPackages/
StarterPlayer/
  StarterPlayerScripts/
    Client/                   <- src/client
      Bootstrap.client.luau
      Controllers/ Input, Camera, Harvest, TrainRide, Interaction, Inventory, Crafting,
                   Train, Expedition, Bestiary, Quest, Shop, Settings, Notification, Emote,
                   EnvironmentFeel, UILocalization
      UI/          Theme, Components/*, Screens/*
StarterGui/                   (vide : UI construite en code, core UI configurée par script)
Workspace/                    (runtime : Hub, ExpeditionRoute, BiomeZones, ActiveTrain)
ServerStorage/
  Templates/                  <- src/serverStorage (mappé dans default.project.json et test.project.json)
    Train/, Creatures/, Islands/, Props/, Chests/
Lighting, SoundService      (presets et groupes définis par code)
```

**Choix** : l'UI et les modèles sont générés par code ou exportés en `.rbxm` dans le dépôt ; aucune
modification Studio non versionnée. Les identifiants `src/serverStorage` et `src/client` sont
ajoutés aux deux projets Rojo et à `verify-project.luau`. Les briques existantes (`Logger`,
`Signal`, `Lifecycle`, `MapGen`, `MapBuilder`, CI, tests, `verify-project`) sont réutilisées.
Sculta sert à modéliser les props mécaniques (wagons, cristaux, engrenages) exportés ensuite dans
les templates ; pour les assets voxel, voir la règle des 4 teintes par voxel (partie 1, § 2.1) et
[l'annexe budget de polygones](ANNEXE_BUDGET_POLYGONES.md).

### 9.2 Serveur vs client

| Système | Côté | Raison |
| --- | --- | --- |
| Profils, inventaire, soute, crafting, XP, quêtes, déblocages, bestiaire, apprivoisement, coffres, secrets, achats | Serveur | Autorité et anti-triche |
| État d'expédition, embarquement, événements, spawns, îles, nœuds | Serveur | Tous les joueurs voient la même chose |
| Trajet du train (distance, phase, vitesse) | Serveur | Déterministe, synchronisé |
| Interpolation du train, transport local du personnage | Client | Fluidité 60 i/s, pas de bande passante par frame |
| Caméra, entrées, UI, sons, particules, textes localisés | Client | Latence nulle, confort |
| Effets de biome (ColorCorrection, Atmosphere) | Serveur (Tween) + particules client | Ambiance partagée, coût réseau nul |
| Confirmations de gain, animations de récolte | Client après validation serveur | Pas de gain prédit |

### 9.3 RemoteEvents et RemoteFunctions

Tous passent par `RemoteGuard` : vérification de type et de schéma, liste blanche d'actions,
limitation de débit par joueur (4–8 requêtes/s), journalisation des rejets. Les `RemoteFunction` ont
un délai client de 5 s.

| Nom | Type | Sens | Charge utile | Validation serveur |
| --- | --- | --- | --- | --- |
| `ClientReady` | Event | C → S | `{}` | Envoie l'instantané initial |
| `StateSnapshot` | Event | S → C | Profil public, train, bestiaire, quêtes, daily, déblocages | — |
| `Notify` | Event | S → C | `{ kind, title, text, icon, duration }` | — |
| `InventoryChanged` | Event | S → C | `{ itemId, delta }`, soute | — |
| `TrainChanged` | Event | S → C | Train complet (chargement, apparence, palier) | — |
| `CraftRequest` | Function | C → S | `{ recipeId, requestId }` | Type, distance Atelier ≤ 12 studs, ingrédients, plan, état, verrou |
| `TrainAction` | Event | C → S | `{ action, payload }` (`setLoadout`, `moveWagon`, `setAppearance`, `upgradeLocomotive`) | Liste blanche, appartenance, coûts, paliers |
| `ExpeditionAction` | Event | C → S | `{ action, biomeId? }` (`create`, `join`, `leave`, `startNow`, `return`) | État courant, droits, biome débloqué, chef valide |
| `ExpeditionState` | Event | S → C | `{ phase, biomeId, hostUserId, passengers, endsAt }` | — |
| `ClaimQuestRequest` | Function | C → S | `{ questId }` | État `complete`, non réclamée |
| `ClaimDailyRequest` | Function | C → S | `{}` | Jour UTC, série |
| `BestiaryChanged` | Event | S → C | Entrée modifiée | — |
| `QuestChanged` | Event | S → C | Liste des quêtes actives | — |
| `EmoteRequest` | Event | C → S | `{ emoteId }` | Liste blanche, cooldown 2 s |
| `EmotePlayed` | Event | S → C | `{ userId, emoteId }` | Relais ≤ 60 studs |
| `KudosRequest` | Event | C → S | `{ targetUserId }` | 1/jour/train, cible valide |
| `SettingsChanged` | Event | C → S | `{ key, value }` | Clés et types autorisés |

**Sans remote dédié** : récolte, coffres, secrets, appâts et apprivoisement passent par
`ProximityPrompt.Triggered` côté serveur (distance, ligne de vue, état, cooldown). Achat :
`MarketplaceService` côté client, grant par `ProcessReceipt`.

### 9.4 DataStore (compléments techniques)

- `ProfileStore` épinglé dans `wally.toml` ; en Studio, mode mock ; en production, verrou de session
  natif.
- `StateSnapshot` envoyé après `ClientReady` ; toutes les modifications ultérieures sont des deltas
  ou des instantanés ciblés, limités à 4 Ko.
- Reçus : `ReceiptStore` séparé, `UpdateAsync` par `PurchaseId`, jamais dans le profil.
- `BindToClose` : sauvegardes en parallèle, attente maximale 25 s, journalisation des échecs.
- Aucun accès DataStore depuis le client, aucun identifiant de joueur dans les logs publics.

### 9.5 Sécurité serveur (checklist)

1. Toute décision de jeu est serveur ; le client n'envoie que des intentions.
2. Distance vérifiée pour chaque interaction (≤ 12 studs, tolérance 4 studs de latence).
3. Limitation de débit et taille de charge utile sur chaque remote.
4. Machines à états vérifiées (pas de craft en voyage, pas de join après départ).
5. Idempotence : requêtes de craft, réclamations, reçus, coffres.
6. Aucune confiance aux quantités, aux statistiques ni aux identifiants d'objets envoyés.
7. Pas d'échange joueur en V1 ; pas de construction libre.
8. Prompts avec `RequiresLineOfSight` et distance maximale.
9. Textes affichés uniquement issus des données du jeu (pas de texte libre en V1).
10. Aucun secret dans le code ou les logs ; clés et identifiants hors dépôt.
11. Pas de `loadstring`, pas de `require` dynamique côté client.
12. Tests d'abus automatisés : spam de prompts, craft sans ressources, double réclamation, téléport,
    interaction à travers un mur.

### 9.6 Optimisation et budgets

Les budgets sont exprimés en **triangles** (pas en nombre de parties) et détaillés asset par asset
dans l'[annexe budget de polygones](ANNEXE_BUDGET_POLYGONES.md). Règles de comptage : 1 face carrée
= 2 triangles ; un `Part` cubique = 12 triangles ; un `MeshPart` voxel ne compte que ses faces
exposées. Chaque asset est détaillé en couleurs par la technique des **teintes par voxel**
(partie 1, § 2.1) : **4 teintes par face par défaut, 16 au maximum** pour la liste fermée des assets
héros (atlas héros dédié 128 × 128 px), **2** pour les petits décors ≤ 80 triangles, **1** pour les
placeholders, pour 0 triangle en plus.

| Élément | Cible | Plafond | Remarques |
| --- | --- | --- | --- |
| Voxel unité (4 studs) | 12 tris (Part) | 2–10 tris (mesh censuré) | Faces cachées supprimées ; 4 teintes par face |
| Terrain d'île | 8 000 tris | 12 000 tris | 1–2 MeshParts, 1 atlas biome |
| Île complète (terrain + props + nœuds + interactifs + coffres + quai) | 25 000 tris | 30 000 tris | 1 île active par serveur |
| Coffre (exemple de la démo) | 150 tris | 350 tris | 144 tris mesurés en 1, 2, 4 et 16 teintes (démo) |
| Locomotive | 1 800 tris | 2 500 tris | ≤ 6 MeshParts ; modules cosmétiques ≤ 300 tris |
| Wagon | 1 100 tris | 1 600 tris | ≤ 5 MeshParts |
| Convoi complet (7 voitures) | 9 500 tris | 12 000 tris | ≤ 30 MeshParts |
| Écho (commun → légendaire) | 300 → 1 100 tris | 1 500 tris | ≤ 4 MeshParts, ≤ 25 parties, 10 actifs max |
| Créatures actives (10 max) | ≈ 5 600 tris | 9 000 tris | Spawners actifs à moins de 120 studs d'un joueur |
| Scène gare (8 joueurs) | 47 000 tris | 100 000 tris (mobile) / 200 000 (PC) | 1 200 MeshParts/Parts max |
| Scène exploration (8 joueurs) | 55 000 tris | 120 000 tris (mobile) / 250 000 (PC) | Comprend 8 avatars forfaitaires à 2 000 tris |
| Scène voyage | 45 000 tris | 90 000 tris (mobile) / 180 000 (PC) | Convoi + voie + corridor + île qui approche |
| Gare (bâtiment + modules) | 12 000 tris | 15 000 tris | ≤ 8 MeshParts pour le bâtiment |
| PNJ (Brio) | 800 tris | 1 500 tris | ≤ 4 MeshParts |
| VFX (mesh d'émetteur) | 0–20 tris | 60 tris | Pool de 24, ≤ 6 émetteurs actifs par île |
| Lumières dynamiques | ≤ 4 par île | 4 par île | Le reste en matériau `Neon` émissif |
| Textures 3D | atlas 64 × 64 px (biome), 128 × 128 px (commun), 128 × 128 px (héros, 16 teintes) | 128 × 128 px en V1 | `ResamplerMode = Pixelated`, ≤ 800 Ko décompressés |
| UI | 0 triangle | 0 triangle | 45 icônes 48 × 48 px, atlas 512 × 512 px |
| Serveur | CPU moyen < 8 ms | pic < 12 ms | Boucle `TrainMotion` (Heartbeat) + tick global 1 Hz |
| Client mobile | mémoire < 1 200 Mo, 30 i/s | — | Cibles à mesurer en phase 9 |
| Chargement d'île | < 2 s côté serveur | — | Instanciation depuis blueprint |
| Réseau | aucun remote par frame | charge utile < 1 Ko | Attributs pour l'état, deltas ciblés |

**Techniques** : faces exposées uniquement et volumes intérieurs non maillés ; atlas de tuiles
4 teintes partagés par biome (le détail vient de la texture, pas des triangles) ; îles créées à la
demande et réinitialisées entre deux expéditions ; modèles de trains et créatures clonés depuis
`ServerStorage` ; pool de 24 effets ; `CastShadow = false` sur les petits décors ; pas d'empilement
de transparences ; textures 3D ≤ 128 px ; boucles serveur limitées à `TrainMotion` (Heartbeat) et
un tick global à 1 Hz ; aucun `while true` par joueur ; connexions nettoyées à l'arrêt (Lifecycle) ;
attributs pour l'état synchronisé ; collisions `CollisionFidelity = Box` ou `Hull` ;
`RenderFidelity = Automatic` sur les MeshParts, `Precise` réservé à la locomotive et aux Échos
héros.

**Contrôle** : manifeste `assets-budget.json` généré par l'exporteur voxel ;
`scripts/audit-assets.luau` compare chaque asset et chaque scène aux budgets de l'annexe ;
`tests/unit/AssetBudget.test.luau` échoue en cas de dépassement (intégré à la CI). Portes de
validation : phase 3 (île ≤ 25 000 tris), phase 5 (Écho ≤ 1 500 tris), phase 9 (mesures des scènes
dans l'onglet Performance de Studio, sur mobile et PC). En cas de dépassement : supprimer des voxels
décoratifs, remplacer la géométrie par une tuile 4 teintes, partager l'atlas, désactiver les ombres
des petits props, simplifier la collision.

### 9.7 Streaming et monde

- Une place unique, `Workspace.StreamingEnabled = true`, `StreamingMinRadius = 192`,
  `StreamingTargetRadius = 512` (à ajuster en phase 9).
- Gare à l'origine ; 5 zones-biomes placées à 1 500–2 500 studs sur cinq rayons. Une seule zone
  active à la fois ; les autres sont vides.
- `ModelStreamingMode` : train et modèle d'expédition actif = `Persistent` ; île et voie = `Atomic`.
  Seule l'île active est instanciée, à son emplacement fixe, au début de l'expédition ; elle est
  détruite ou réinitialisée au retour.
- La voie est générée le long de la spline par `RailBuilder` (segments de 8 studs, ~300 parties,
  `Atomic`) ; le train roule dessus pendant le trajet. La durée du trajet vient de la distance et de
  la vitesse (20–35 s).
- Préchargement côté client : `RequestStreamAroundAsync` sur le quai d'arrivée pendant le trajet,
  pour que l'île soit prête à l'arrivée.
- La logique serveur ne dépend jamais du streaming client : les instances existent côté serveur
  quelle que soit la visibilité des clients.
- Ambiance : le serveur tween `Lighting` (ColorCorrection, Atmosphere, Bloom) à l'arrivée ; les
  particules et sons d'ambiance sont locaux au client.

### 9.8 Liste des scripts nécessaires

**Partagé (pur, testable sous Lune)** : `Signal`, `Logger`, `Lifecycle` (existants) ; `Net`,
`RateLimiter`, `TableUtil`, `Serializer` ; `GameConfig`, `Balance`, `ItemDefs`, `BiomeDefs`,
`CreatureDefs`, `RecipeDefs`, `QuestDefs`, `EventDefs`, `ShopDefs`, `UIConfig` ; `RailPath`,
`TrainRules`, `InventoryRules`, `HarvestRules`, `CraftRules`, `LootRules`, `TameRules`,
`ProgressionRules`, `QuestRules`, `CollectionRules`, `EventRules`, `GardenRules`.

**Serveur** : `Bootstrap.server` ; `ProfileTemplate`, `ProfileStoreAdapter`, `Migrations`,
`ReceiptStore` ; `RemoteGuard`, `Validators` ; `PlayerDataService`, `ExpeditionService`,
`BoardingService`, `TrainService`, `BiomeService`, `HarvestService`, `InventoryService`,
`CraftingService`, `CreatureService`, `BestiaryService`, `QuestService`, `DailyRewardService`,
`EventService`, `ChestService`, `SecretService`, `GardenService`, `SocialService`,
`MonetizationService` ; `IslandBuilder`, `RailBuilder`, `EnvironmentController`, `SpawnManager` ;
`TrainAssembler`, `TrainMotion`, `CarEffects`.

**Client** : `Bootstrap.client` ; `InputController`, `CameraController`, `HarvestController`,
`TrainRideController`, `InteractionController`, `InventoryController`, `CraftingController`,
`TrainController`, `ExpeditionController`, `BestiaryController`, `QuestController`,
`ShopController`, `SettingsController`, `NotificationController`, `EmoteController`,
`EnvironmentFeelController`, `UILocalizationController` ; `Theme`,
`Components/{Panel, Button, Modal, ProgressBar, ItemSlot, Toast, Tabs, Badge}` ;
`Screens/{MainMenu, Inventory, BiomeMap, TrainScreen, UpgradeScreen, Bestiary, Shop, Quests,
Settings, Notifications, HarvestHud, DepartureBoard, LootRecap}`.

**Tests et outils** : un fichier `tests/unit/<Module>.test.luau` par module `Game/` et `Config/` ;
suites cloud `IslandBuilder`, `TrainAssembler`, `TrainMotion`, `HarvestPrompt` (lieu de test réel) ;
`scripts/validate-content.luau` (cohérence IDs, recettes, quêtes, biomes) ;
`scripts/audit-assets.luau` + `tests/unit/AssetBudget.test.luau` (budgets de triangles et de
textures, voir l'annexe) ; mise à jour de `scripts/verify-project.luau` (nouveaux mappings Rojo,
fichiers requis, absence de secrets, garde-fous des workflows).

### 9.9 Liste des modèles 3D à créer (V1)

Chaque modèle est construit en voxels de 4 studs (faces exposées uniquement) et **détaillé en
couleurs** : 4 teintes par face via une tuile 2 × 2 de l'atlas, ce qui fait percevoir 4 sous-blocs
de 2 studs par face sans aucun triangle ajouté (partie 1, § 2.1) ; la liste fermée des
assets héros (coffres, locomotive, Brio, Échos légendaires) utilise l'atlas héros dédié (tuile
4 × 4, 16 teintes). Les budgets de triangles par
modèle sont dans l'[annexe](ANNEXE_BUDGET_POLYGONES.md) et rappelés au § 9.6 ; un asset qui dépasse
son budget est refusé par l'audit.

| Catégorie | Quantité | Détails |
| --- | --- | --- |
| Îles et terrains | 5 kits | 1 kit de props par biome (~10 modèles chacun : arbres, champignons, cristaux, blocs de glace, nuages, basalte, arches…) ; le terrain est généré par `IslandBuilder` à partir de données |
| Gare (hub) | ~15 | Bâtiment de la Grande Gare, tableau des départs, horloge, 8 quais numérotés, bancs, lampadaires, panneaux, clôtures, Brio (PNJ voxel) |
| Nœuds de ressources | 30 | 20 nœuds (1 par ressource) + 5 nœuds rares (variantes lumineuses) + 5 grandes veines co-op |
| Coffres | 3 | Coffres Bois, Verre, Or |
| Éléments interactifs | ~15 | 3 totems, cristaux résonants, 3 socles de givre, cloches et girouettes, 3 vannes et cheminées, autels du cratère, graines plantées |
| Locomotives | 5 | Base T0 + kits visuels T1 à T5 |
| Wagons | 6 + intérieurs | Maison, Atelier, Stockage, Laboratoire, Jardin, Exposition ; ~25 objets d'intérieur (établi, lit, coffres, cheminée, parcelles, socles, étagères, sièges) |
| Décorations de train | ~20 | 8 toppers (fanion, lanterne, antenne, plante, cristal, nuage, flamme, prisme), 12 petits décors posables |
| Échos | 25 rigs | 12–25 parties chacun (≤ 4 MeshParts) ; variantes chromatiques par recoloriage + aura, sans nouveau rig |
| Effets | 12 préfabs | Éclats de récolte (5 matières), poussière de rail, vapeur, étincelles de coffre, cœurs d'appâtage, aura chromatique, confettis, lucioles |
| UI | ~45 icônes + 3 illustrations | 20 ressources, 5 Noyaux, 6 wagons, 6 onglets, 8 divers ; logo, bannière de gare, carte à 5 nœuds |
| Audio | ~25 sons | 5 ambiances, 3 musiques (gare, voyage, île), 2 sifflets, vapeur, rails, 5 sons de récolte, 5 sons d'Écho, sons d'UI |

[Suite : Partie 4 — Interface, phases, publication](GDD_4_UI_PHASES_PUBLICATION.md)
