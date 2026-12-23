# BLOCK EXPRESS — Quai de la gare (phase 2)

Le quai de la gare est construit en code dans `IslandBuilder.buildStation` (modèle `Quay` sous
`Station`), en complément de la dalle `Platform` de la phase 1. Il occupe le côté du train
(x de 4 à 13, z de −60 à 10) et reste au même niveau que le sol du train (y = 5).

## Contenu du modèle `Quay`

| Partie | Rôle | Dimensions / position |
| --- | --- | --- |
| `QuayDeck` | Tablier en bois le long du train, dessus à y = 5,02 (évite le z-fighting avec `Platform`, dessus y = 5) | 9 × 0,6 × 70, centre (8,5 ; 4,72 ; −25) |
| `QuayEdge` | Bandeau corail de sécurité côté voie | 0,5 × 0,3 × 70, centre (4,25 ; 5,17 ; −25) |
| `QuayFlagPole` / `QuayFlag` | Mât et fanion (coral) ; le nom du joueur chef pourra être affiché ici plus tard | pôle (15,2 ; 9 ; −42), fanion (16,75 ; 11,9 ; −42) |
| `QuayNumberBoard` | Panneau numéroté (crème) du quai | 2,4 × 1,6 × 0,2, centre (15,2 ; 8,4 ; −41,7) |
| `QuayLampPost_1/2` + `QuayLampGlow_1/2` | Deux lampadaires avec lanterne chaude | z = −8 et −52, x = 13,6 |
| `QuayBenchSeat`, `QuayBenchBack`, `QuayBenchLeg_1/2` | Banc en bois face au train | x ≈ 12,6–13,65, z = −27 |

Attributs du modèle : `Number = 1`, `Length = 70`, `TopY = 5.02`. Toutes les pièces sont ancrées,
en matériau `SmoothPlastic` et en couleurs unies de la palette du prototype (quai bois, corail,
métal, crème, lanterne). Le spawn `Spawn` reste en (10 ; 4,5 ; −20), sur le tablier.

## Limites

- Un seul quai (le quai 1) alors que le GDD prévoit 8 quais en phase 7 : la structure est prête à
  être dupliquée par numéro (`Quay`, `Number`, `Length`).
- Pas de nom de joueur ni de fanion dynamique sur le quai pour l'instant ; pas de PNJ Brio, ni de
  table des départs illustrée.
- Rendu visuel non vérifié dans Roblox Studio (pas de PC) : les positions et dimensions sont
  vérifiées par le test headless de démarrage (`tests/headless/FullLoop.test.luau`).
