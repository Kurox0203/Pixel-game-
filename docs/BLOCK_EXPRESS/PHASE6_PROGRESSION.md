# BLOCK EXPRESS — Phase 6 : progression, crafting, quêtes, jardin et quotidien

Référence : GDD partie 2 § 6.3–6.6 et § 6.9, GDD partie 1 § 3–4.3. Cette phase ajoute la boucle
longue (T0 → T5, 5 biomes), l'Atelier/UpgradeScreen, les 12 quêtes de ligne, les quêtes
secondaires et quotidiennes, le Jardin, les récompenses de connexion et l'écran Bestiaire dédié.
Les biomes 2–5 restent des données (le monde ne contient que l'île Forêt) : déblocages et recettes
sont vérifiés par les règles et une simulation complète, pas encore par une expédition réelle.

## Règles pures (`src/shared`)

- `Config/RecipeDefs.luau` : 35 recettes. 20 à l'Atelier (4 wagons, 2 maillets, 4 billets, 7
  appâts, 3 décorations) et 14 améliorations (locomotive T1–T5, Stockage N2/N3, Laboratoire
  N2/N3, Jardin N2/N3, Exposition N2, Atelier N2/N3). Durée 0 s (consommables) ou 3 s (wagons,
  outils, améliorations). `itemName` centralise les libellés.
- `Game/CraftRules.luau` : `check`, `apply` atomique (aucune mutation en cas d'échec), `view`
  (cartes d'Atelier/Améliorations), raisons `missing_items`, `missing_blueprint`, `missing_core`,
  `missing_wagon`, `missing_wagon_level`, `wrong_station`, `already_owned`, `needs_previous`,
  `tier_too_low`, `tool_too_low`, `unknown_recipe`. Les Noyaux ne sont jamais consommés, les
  billets sont consommés au déblocage.
- `Game/UnlockRules.luau` : 4 déblocages (Désert de cristal, Royaume glacé, Îles célestes, Monde
  volcanique). Chacun exige le Noyau du biome précédent et son Billet ; `unlock` retire le billet
  et marque le biome. La Forêt est toujours débloquée.
- `Game/ProgressionRules.luau` : source d'XP unique `profile.quests.xp`, courbe
  `80 + 20 × N` (rang 30 = 11 020 XP), +5 Prismes par rang, titres aux rangs 5/10/20/30,
  emplacements de décoration aux rangs 10/20/30. XP GDD : première recette +100, déblocage
  biome +150, coffre +30, expédition +40, secret +200, événement réussi +60, etc.
- `Game/GardenRules.luau` : Wagon Jardin N1/N2/N3 = 4/5/6 parcelles. Planter consomme une graine
  (booléen historique = 1 ou compteur) ; la plante est mûre quand
  `profile.stats.expeditions >= readyExpedition` (`+1`, donc après l'expédition suivante
  terminée). Récolte à quai : ressource du biome ×6 + Graine de Sylve ×2, parcelle libérée.
- `Game/DailyRules.luau` : cycle de 7 jours conforme au GDD § 6.9, cosmétiques/consommables
  uniquement (jamais de puissance) : D1 10 Prismes + 5 Appâts de Sylve ; D2 15 Prismes ; D3
  2 Graines (biome débloqué, choix déterministe par clé de jour) + 3 Appâts de Sylve ; D4 20
  Prismes + 1 Appât Royal ; D5 15 Prismes + 10 Fibre de Mousse + 10 Bois de Sylve ; D6 25
  Prismes + 3 Appâts Royaux ; D7 40 Prismes + Casquette de chef de gare. Clé UTC, réclamation
  idempotente, série conservée 36 h puis retour au jour 1. Horloge injectable (`context.clock`).
- `Game/QuestDefs.luau` / `QuestRules.luau` / `QuestViewModel.luau` : 12 quêtes de ligne, 5
  secondaires toutes actives, pool de 8 quotidiennes dont 3 tirées par jour UTC. Champs étendus
  `wagonId`, `recipeId`. Vue 3 onglets (Ligne, Secondaires, Quotidiennes), rang, total à réclamer.
- `Game/BestiaryViewModel.luau` : 10 espèces (5 Forêt, 5 Désert) triées par biome puis nom,
  états Inconnu / Découvert / Apprivoisé / Chroma, compteurs par biome, complétion, anecdotes.

## Serveur (`src/server/systems`)

- `ProgressionService.luau` : `addXp` / `announce` / `getSummary` ; rangs, Prismes, titres,
  emplacements déco et notifications (annonce différée via `:announce` pour éviter les doublons).
- `CraftingService.luau` : `CraftRequest(recipeId, requestId)`,
  `UnlockRequest(biomeId)`, `CraftSync`, `CraftRefresh`. Atelier à quai uniquement
  (`phase == "Station"`). Recettes instantanées appliquées tout de suite ; wagons, outils et
  améliorations planifiés sur 3 s (`Heartbeat`) avec verrou par joueur, résultats uniques par
  `requestId` (rejeu sans effet), consommation des ingrédients à la validation finale. Hooks
  quêtes `onCrafted`, `onWagonBuilt`, `onTierUp`, `onUnlock` ; +100 XP à la première fabrication.
- `GardenService.luau` : `GardenRequest`, `GardenPlant(plot, seedId)`, `GardenHarvest(plot)`,
  `GardenSync`. Vérifie le wagon, le quai, la graine, la maturité ; +6 ressource et +2 graines ;
  hook `onGardenHarvest` ; sync après chaque requête.
- `DailyRewardService.luau` : `DailyRequest`, `DailyClaim`, `DailySync` ; `getView` ; utilise
  `context.clock` si fourni, sinon `os.time()`. Notifications de gain et de série réinitialisée.
- `QuestService.luau` : 3 onglets, réclamations idempotentes, réconciliation après claim
  (`reconcileState`), hooks `onCrafted/onWagonBuilt/onTierUp/onUnlock/onBaitPlaced/onRareHarvest/
  onGardenHarvest/onEventSuccess/onDiscovered/onChromaTamed/onHeart` et +40 XP par expédition.
- Hooks existants : `HarvestService` (+30 XP coffre, hook récolte rare, bonus maillet T2 +1 sur
  3 récoltes), `SecretService` (+200 XP), `EventService` (+60 XP), `CreatureService` (XP et
  `BestiarySync`/`BestiaryRequest`), `ExpeditionService` (compte les expéditions terminées dans
  `profile.stats.expeditions` pour la croissance du jardin), `IslandBuilder` (`NodeHandle.rare`),
  `ProfileTemplate` (`progression`, `crafting`, `daily`, `quests.xp`), `init.server.luau`.

## Client (`src/client`)

- `init.client.luau` démarre `QuestScreen`, `UpgradeScreen` et `BestiaryScreen` avec
  `AudioController`.
- `QuestScreen.luau` : bouton « Quêtes » 132 × 46 à `(156, -16)`, panneau 380 × 528, en-tête XP
  + rang, 3 onglets, pagination 5 lignes, bouton Réclamer, badge total. Le bouton « Cadeau »
  ouvre l'overlay « Récompense du jour » : grille de 7 cases (jour courant surligné, états
  Aujourd'hui/Réclamé/Reçu/À venir), bouton Réclamer 150 × 44, Fermer, sync `DailySync`.
- `UpgradeScreen.luau` : bouton « Atelier » 132 × 46 à `(296, -16)`, 4 onglets (Atelier 20
  recettes, Améliorations 14, Voyages 4, Jardin 6 parcelles + sélecteur de graines), pagination
  4 cartes, statut verrouillé/possible/en cours/possédé, `CraftSync`/`GardenSync`, touche U.
- `BestiaryScreen.luau` : bouton « Bestiaire » 132 × 46 à `(436, -16)`, 10 espèces sur 2 pages
  de 5, compteurs Forêt/Désert, états colorés, fiche « ??? » tant que non découvert,
  `BestiaryRequest`/`BestiarySync`, touche B.

## Tests

- Unitaires : `CraftRules`, `ProgressionRules`, `GardenRules`, `DailyRules`, `QuestPhase6`,
  `BestiaryViewModel`, `ProgressionSimulation` (compte neuf → T5, 5 biomes, 12 quêtes
  réclamées, 3 900 XP) + suites existantes adaptées.
- Headless : `Crafting` (instantané, 3 s, verrou occupé, rejeu `requestId`, atomicité, quai,
  déblocage, T1 + quête 6), `Garden` (wagon, pousse, récolte, 4/5/6 parcelles, isolement),
  `Daily` (horloge injectée, cycle GDD, 36 h, sync), `DailyClient` (overlay, grille, claim,
  lendemain), `UpgradeClient` (Atelier, Améliorations, Voyages, Jardin via vrais remotes),
  `BestiaryClient` (sync BestiarySync, pages, états, compteurs), `QuestClient` (12 quêtes,
  3 onglets, pagination, rang), plus les suites existantes.
- `verify-project` référence tous les fichiers de la phase ; `run-save` et `run-mock` inchangés.

## Limites connues

- Biomes 2–5 absents du monde (chantier parallèle « Biomes 2 à 5 et 15 Échos ») : les
  déblocages, billets, Noyaux et ressources sont testés en règles/simulation, pas encore
  récoltables en expédition réelle. Les spawns Désert, la pose d'appât au sol et l'assignation
  Exposition automatique restent hors phase.
- Pas de test Studio/visuel, tactile, gamepad ou multi-clients réel (pas de PC).
- « Rythme validé par 5 testeurs » reste non coché : aucun testeur réel n'est disponible ici.
