# BLOCK EXPRESS — Règles de récolte, soute et trajet (phase 2/3)

Ce lot branche les statistiques du train (`TrainRules.computeStats`) sur la boucle de jeu :
rendement, soute et durée de trajet. Références : GDD partie 1 § 4.3, partie 2 § 6.2 et § 6.4.

## Règles pures (`src/shared/Game/HarvestRules.luau`)

- `BASE_RESOURCE_YIELD = 10` : unités de ressource de base par coup de pioche.
- `computeYield(base, yieldBonusPercent, eventMultiplier)` :
  `floor(base × (1 + bonus / 100) × multiplicateur + 0,5)`.
  Rendement par palier : T0 10, T1 11, T2 12, T3 13, T4 14, T5 15 ; l'événement
  *Pluie de spores* applique ×2 (Sporange) ; entrées invalides → valeurs neutres.
- `totalCargo(profile)` : somme des `profile.resources` de tous les biomes.
- `addToCargo(profile, resourceId, amount, capacity)` : ajoute `amount` dans la limite de
  `capacity` ; renvoie `{ added, lost, total, full }`. Le surplus est perdu (jamais de blocage),
  le joueur reçoit « Soute pleine, X perdu(s) ». Ressource inconnue → rien d'ajouté, tout perdu.
- `TrainRules.effectiveSpeed(baseSpeed, travelFactor)` : `base / facteur` (facteur borné
  0,1–1, invalide → 1). T0 = 60 studs/s (10 s pour 600 studs), T5 = 100 studs/s (6 s).

## Intégration serveur

- `HarvestService` lit `context.train.stats` (train du chef actif) à chaque coup : rendement,
  capacité de soute (`cargoCapacity`), mise à jour du profil via `TrainService.updateProfile`
  (ressources + `stats.harvests`, `stats.chests` à l'ouverture d'un coffre).
- Le compteur `Éclats` reste +1 par coup (HUD et tests de la phase 1) ; la ressource réelle est
  stockée dans `profile.resources[resourceId]`. Une notification unique affiche
  `Ressource : n/3 (+1 Éclats) — +X Ressource [— Soute pleine, Y perdu]`.
- `ExpeditionService` utilise `TrainRules.effectiveSpeed` pour l'aller et le retour.
- `src/server/init.server.luau` retourne `lifecycle.context` (ignoré par Roblox) pour que le
  harnais headless puisse préparer un profil (palier T5, Stockage N3) avant le départ.

## Phase 4 — grandes veines et maillets

- **Grandes veines co-op** : une par biome (`def.coopVein`, Part `CoopVein` de 6 studs, 3 coups
  partagés par expédition). Le serveur exige au moins 2 membres du convoi à moins de 8 studs
  (`HarvestRules.COOP_VEIN_MIN_PLAYERS`, `COOP_VEIN_RADIUS`) ; sinon le coup est refusé avec un
  message clair, sans consommer de coup. Avec 2 joueurs, le déclencheur reçoit la ressource
  rare du biome avec un rendement de base ×3 (`COOP_VEIN_MULTIPLIER`) avant bonus de train, de
  convoi et d'événement. La veine s'assombrit puis se désactive à 0 coup ; elle est masquée avec
  son prompt quand l'île est inactive et réinitialisée à chaque expédition.
- **Maillets et temps de maintien** : `HarvestRules.toolHoldSeconds(tier)` renvoie 1.2 s (T0),
  0.9 s (T1), 0.7 s (T2). `HarvestService` mémorise l'heure du dernier coup réussi par joueur
  et refuse côté serveur tout coup arrivé trop tôt (tolérance 0,05 s) ; `HarvestHud` ajuste
  localement `HoldDuration` des prompts de récolte selon le palier du joueur, sans faire
  confiance au client. `HarvestRules.mailletBonus(tier, harvests)` donne +1 ressource tous les
  3 coups réussis au T2.
- **Inventaire, soute, barre rapide** : déjà livrés en phases 6/8 (`InventoryView`,
  `InventoryScreen`, jauge de soute, `UiSync`/`UiUpdate`, prompts de pose des appâts/graines,
  boutons rapides du HUD). Voir [`PHASE8_UI.md`](PHASE8_UI.md).

## Tests

- `tests/unit/HarvestRules.test.luau` (5 tests) : rendement par palier et événement ×2,
  plafond de soute et surplus perdu, capacité 150–550, vitesse effective, temps de maintien
  T0/T1/T2, bonus T2 tous les 3 coups et multiplicateur co-op ×3.
- `tests/unit/Biomes.test.luau` : une grande veine par biome, sur sol plat, liée à la ressource
  rare du biome.
- `tests/headless/Stats.test.luau` (2 tests) : T0 (10 unités/coup, 10 s, stats de profil) ;
  chef T5 + Stockage N3 (trajet et retour ≈ 6 s, +50 % de rendement, soute plafonnée à 550,
  alertes « Soute pleine », Éclats inchangés).
- `tests/headless/Phase4.test.luau` (2 tests) : veine refusée seul / à distance, acceptée à 2
  avec rendement rare ×3 et 3 coups partagés ; rejet serveur des coups trop rapides, paliers
  T0/T1/T2 et +1 ressource au 3e coup T2. `tests/headless/Forest.test.luau`,
  `tests/headless/FullLoop.test.luau`, `tests/headless/Biomes.test.luau`,
  `tests/headless/Event.test.luau`, `tests/headless/Secret.test.luau` et
  `tests/headless/Phase8UI.test.luau` vérifient aussi le prompt, les distances refusées, la
  persistance et le `HoldDuration` local T1.

## Limites

- Recharge automatique des nœuds après 30 s non implémentée : un nœud ou une veine épuisé reste
  désactivé jusqu'à la réinitialisation de l'expédition suivante.
- Le bouton « Poser » de l'écran Inventaire prépare le choix localement ; la pose réelle d'un
  appât passe par le prompt de l'Écho et la plantation par l'écran Atelier/Jardin.
- Les coûts de trajet et le rendement reposent sur le train du chef pour tous les passagers.
