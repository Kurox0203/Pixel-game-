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

## Tests

- `tests/unit/HarvestRules.test.luau` (4 tests) : rendement par palier et événement ×2,
  plafond de soute et surplus perdu, capacité 150–550, vitesse effective.
- `tests/headless/Stats.test.luau` (2 tests) : T0 (10 unités/coup, 10 s, stats de profil) ;
  chef T5 + Stockage N3 (trajet et retour ≈ 6 s, +50 % de rendement, soute plafonnée à 550,
  alertes « Soute pleine », Éclats inchangés).

## Limites

- Pas encore de ressources dans les coffres (voir le lot Forêt) ni de bonus de convoi +5 % par
  passager (GDD § 6.10).
- Les coûts de trajet et le rendement reposent sur le train du chef pour tous les passagers.
