# BLOCK EXPRESS — Forêt : secret (totems et voûte) et événement Pluie de spores (phase 3)

Suite de [FOREST_ISLAND.md](FOREST_ISLAND.md). Deux systèmes de la tranche verticale Forêt :
le secret de la Sylve et l'événement Pluie de spores avec son ambiance.

## Secret : totems et voûte

Référence GDD partie 1 § 3.1 / partie 2 § 6.7. Le secret est **solo-solvable**, sans guide :
tous les éléments sont dans la clairière cachée (rayon 16 autour de `(80 ; 628)`), à moins de
60 studs les uns des autres.

| Élément | Part | Position | Rôle |
| --- | --- | --- | --- |
| Totem 1 | `Totem_1` | `(70 ; 7 ; 618)` | Coûte 1 Sève Cristalline |
| Totem 2 | `Totem_2` | `(80 ; 7 ; 616)` | Coûte 1 Sève Cristalline |
| Totem 3 | `Totem_3` | `(90 ; 7 ; 618)` | Coûte 1 Sève Cristalline |
| Voûte | `Vault` | `(80 ; 7 ; 634)` | S'ouvre quand les 3 totems sont allumés |
| Moussarbre | `Moussarbre` | `(80 ; 8 ; 640)` | Caché (transparence 1, non collisionnable), réveillé à la résolution |
| Coffre caché | `ChestHidden` | `(70 ; 6,5 ; 630)` | Graine de Sylve à la première ouverture |

- **Règles pures** (`src/shared/Game/SecretRules.luau`, `State = { activated = {false,false,false}, solved }`) :
  `new`, `count`, `isSolved`, `activate(state, totemIndex, hasSeve)` → `"activated"`,
  `"solved"`, `"already"`, `"missing_seve"`, `"solved_already"` ou `"invalid"`. Un totem déjà
  allumé ne coûte rien, un index invalide est rejeté, un état résolu est verrouillé.
- **Service** (`src/server/systems/SecretService.luau`) : un état par joueur, réinitialisé à chaque
  nouvelle expédition (et au retour en gare) ; le secret résolu persiste dans le profil.
  Chaque activation retire 1 Sève Cristalline de `profile.resources.SeveCristalline` ; sans Sève,
  alerte « Il faut 1 Sève Cristalline pour activer ce totem. » et aucun changement.
- **Résolution** : les 3 totems du joueur allumés → `profile.secrets.Foret = true`,
  `profile.items.cores.NoyauDeSylve = true`, la voûte passe `Open = true` (couleur or), Moussarbre
  passe `Awake = true` (visible, collisionnable), notification « Totem 3/3 activé — la voûte
  s'ouvre et Moussarbre se réveille ! Noyau de Sylve obtenu. » et annonce « La voûte de la Sylve
  s'est ouverte ! » aux autres joueurs. Réessayer ensuite répond « Le secret de la Sylve est déjà
  résolu. » sans consommer de Sève.
- Chaque totem a un prompt « Activer » (1 s, 8 studs) et l'attribut `Activated` (couleur inactive
  `(96,124,104)`, couleur allumée `(120,230,200)`). Parties : `TotemIndex`, `Vault.Open`,
  `Moussarbre.Awake`.
- En multijoueur, chaque joueur a sa propre progression et paie sa propre Sève ; les visuels de
  la voûte et de Moussarbre sont partagés (ouverts pour tous dès la première résolution).

## Événement : Pluie de spores

Référence GDD partie 1 § 3.1 / partie 2 § 6.7. Machine à états pure dans
`src/shared/Game/EventRules.luau` :

| Étape | Durée | Effet |
| --- | --- | --- |
| `Idle` | 90–150 s après l'arrivée (`90 + seed % 61`) | Rien, ambiance claire |
| `Warning` | 5 s | Alerte, brume légère, pollen |
| `Active` | 60 s | Sporange ×2, comptage coopératif des récoltes |
| `Ending` | 3 s | Récompense si ≥ 5 récoltes, retour progressif à l'ambiance claire |
| `Idle` (terminé) | — | Un seul événement par expédition |

- **Graine déterministe** : `expeditionNumber * 7919 + 17` (première expédition : 7 936 →
  déclenchement à 96 s). `EventRules.new(seed)`, `step(state, dt)` (retourne la phase atteinte
  par une transition ou `nil`), `harvestMultiplier(state, resourceId)`, `rewardAmount(count)`.
- **Service** (`src/server/systems/EventService.luau`) v0 : suit la phase `Exploring`, crée et
  avance l'état, réinitialise en quittant l'île ou à l'embarquement. Attributs d'île :
  `EventId = "SporeRain"`, `EventName`, `EventPhase`, `EventRemaining`, `EventTriggerDelay`,
  `EventMultiplier` (2 en `Active`, sinon 1), `EventHarvestCount`, `EventRewardThreshold = 5`.
- **Récolte** : `HarvestService` demande le multiplicateur à `EventService` et signale chaque
  coup réussi (`onHarvest`). En `Active`, Sporange donne 20 au lieu de 10 (T0) ; les autres
  ressources restent à 10. Le compteur coopératif additionne tous les coups réussis pendant
  `Active` (tous joueurs et tous nœuds confondus).
- **Récompense** : à l'entrée en `Ending`, si `EventHarvestCount ≥ 5`, chaque joueur reçoit
  1 Sève Cristalline via `HarvestRules.addToCargo` (plafond de soute respecté ; soute pleine →
  « soute pleine, récompense perdue. »). Sinon, simple message « Pluie de spores terminée. ».
  Messages : « Alerte : une Pluie de spores approche dans 5 s. », « Pluie de spores ! Rendement
  des Sporange ×2 pendant 60 s. », « Pluie de spores terminée : +1 Sève Cristalline. ».

## Ambiance lumineuse et sonore (`EnvironmentController`)

`src/server/World/EnvironmentController.luau` applique l'ambiance selon la phase de l'événement :

| Phase | `AmbientMood` | `FogDensity` | `SoundAmbience` | `ParticleMode` | `SporeRain` |
| --- | --- | --- | --- | --- | --- |
| `Idle` | `Clear` | 0 | `forest_day` | `None` | `false` |
| `Warning` | `SporeWarning` | 0,15 | `forest_warning` | `Pollen` | `false` |
| `Active` | `SporeRain` | 0,35 | `forest_spore_rain` | `Spores` | `true` |
| `Ending` | `SporeFade` | 0,12 | `forest_day` | `Pollen` | `false` |

- Attributs sur `Island` : `AmbientMood`, `FogDensity`, `FogColor` (« r,g,b »), `SoundAmbience`,
  `ParticleMode`, `SporeRain` (consommés par le client / une future couche de rendu).
- Éclairage : si le service `Lighting` existe (vrai Roblox), `FogEnd`, `FogStart` et `FogColor`
  sont ajustés dans un `pcall` ; en headless (pas de `Lighting`), seuls les attributs changent.
- **Son** : aucun asset audio n'est importé (pas de PC/Studio). `SoundAmbience` est un nom de
  cue prêt pour un futur `SoundService` ; aucun son n'est joué pour l'instant.

## Tests

- `tests/unit/SecretRules.test.luau` (3 tests) : état initial, coût/refus/doublon/index invalide,
  résolution et verrouillage.
- `tests/unit/EventRules.test.luau` (3 tests) : délai déterministe 90–150 s, transitions et
  durées 5/60/3, multiplicateur Sporange, seuil de récompense, grand pas de temps.
- `tests/unit/BiomeDefs.test.luau` : 3 totems, voûte et Moussarbre sur sol plat, < 60 studs.
- `tests/headless/Secret.test.luau` (3 tests) : props et ambiance initiale, flux complet à deux
  joueurs (coût Sève, refus sans Sève, totem double, résolution, Noyau de Sylve, pas de double
  récompense, résolution solo de Bob), reset de progression et des visuels entre expéditions.
- `tests/headless/Event.test.luau` (4 tests) : planification et phases avec attributs/ambiance,
  Sporange ×2 + 5 récoltes coopératives + récompense + fin d'événement, moins de 5 récoltes sans
  récompense, soute pleine qui perd la récompense.

## Limites

- v0 : un seul événement par expédition, pas d'XP/Prismes dans la récompense (monnaies phase 6),
  compteur coopératif global (pas de suivi par joueur), pas de particules ni de sons réels, pas de
  vue Studio (visuels vérifiés par attributs/couleurs en headless).
- Moussarbre est un bloc placeholder (pas l'Écho légendaire de la phase 4) ; la Graine de Sylve
  n'est pas encore plantable.
