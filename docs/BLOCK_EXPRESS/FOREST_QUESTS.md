# BLOCK EXPRESS — Quêtes de ligne 1 à 5 (Forêt, phase 3)

Référence GDD partie 2 § 6.6. Les 5 premières quêtes de ligne sont définies, suivies et
réclamables côté serveur (v0 sans écran Quêtes, prévu en phase 5).

## Données (`src/shared/Config/QuestDefs.luau`)

| # | id | Nom | Objectif | Récompense |
| --- | --- | --- | --- | --- |
| 1 | `foret_1_bienvenue` | Bienvenue à bord | `board` ×1 (monter dans le train) | Maillet d'Éclats (T0), 3 Appâts de Sylve, 50 XP |
| 2 | `foret_2_premiere_recolte` | Première récolte | `harvest` BoisDeSylve ×10 | 10 Fibre de Mousse, 100 XP |
| 3 | `foret_3_echo_a_bord` | Un Écho à bord | `tame` ×1 | 5 Appâts de Sylve, 100 XP |
| 4 | `foret_4_coffre_champignon` | Le coffre du grand champignon | `chest` `Chest` ×1 | 1 Graine de Sylve, 100 XP |
| 5 | `foret_5_cle_de_la_sylve` | La clé de la Sylve | `secret` `Foret` ×1 | 250 XP, titre « Ami de la Sylve » |

- Le dialogue avec Brio n'existe pas encore : la quête 1 se termine à l'embarquement (tous les
  joueurs présents). Le Maillet d'Éclats est l'outil de départ T0 (`items.toolTier = 0`).
- La quête 3 attend les Échos (phase 4) : l'objectif et la récompense fonctionnent via le hook
  serveur `onTamed(player, echoId)` ; aucun Écho n'étant présent, elle reste `active` en jeu.
- La quête 4 ne compte que le coffre du chemin (`Chest`), pas le coffre caché (`ChestHidden`).

## Règles pures (`src/shared/Game/QuestRules.luau`)

- États : `locked → active → complete → claimed`. Une seule quête active à la fois ; réclamer
  une quête débloque la suivante (`nextUnlocked`).
- `normalize(line, defs)` : crée les entrées manquantes, borne `progress` à la cible, répare les
  états inconnus et les déblocages séquentiels, active la quête 1 si aucune n'a commencé.
- `applyEvent(line, defs, event)` : met à jour les quêtes actives pour les événements typés
  `board`, `harvest` (`resourceId`, `amount`), `tame`, `chest` (`chestId`), `secret`
  (`biomeId`), `expedition` ; le progrès est plafonné à la cible ; retourne les quêtes
  progressées (`from`, `to`, `completedNow`).
- `claim(line, defs, questId)` : idempotent. Refuse avec `unknown`, `locked`,
  `not_complete` ou `already_claimed` ; en cas de succès marque `claimed`, retourne la
  récompense et la quête suivante débloquée.
- `claimable(line, defs)` liste les quêtes terminées non réclamées.
- v0 : un objectif par quête (compteur unique).

## Service (`src/server/systems/QuestService.luau`)

- Progression stockée dans `profile.quests.line` (sauvegarde v1 existante, aucun changement de
  schéma) ; XP cumulée dans `profile.quests.xp` (compteur provisoire en attendant
  `ProgressionService` en phase 5).
- `ensureQuests` normalise la ligne à l'initialisation, au premier événement et à la réclamation.
- Événements branchés :
  - `ExpeditionService` : `onBoarded` (embarquement, tous les joueurs) et
    `onExpeditionCompleted` (retour en gare).
  - `HarvestService` : `onHarvest(player, resourceId, yield)` après chaque coup réussi ;
    `onChestOpened(player, chest.id)` à l'ouverture d'un coffre.
  - `SecretService` : `onSecretSolved(player, "Foret")` à la résolution du secret.
  - `onTamed(player, echoId)` exposé pour `EchoService` (phase 4).
- Réclamation : `context.quest.claim(player, questId)` (API serveur ; le bouton client arrive
  avec l'écran Quêtes en phase 5). Les récompenses sont appliquées dans `updateProfile` :
  - XP : `profile.quests.xp += xp` ;
  - ressources : ajout direct à `profile.resources` **sans passer par la soute** (GDD § 6.6 :
    les récompenses de quêtes ne consomment pas de soute) ;
  - appâts : `profile.items.baits[...]` ; graines : `profile.items.seeds[...] = true` ;
    titres : `profile.cosmetics.title` ; outil : `toolTier = max(toolTier, reward.toolTier)`.
- Notifications : « Quête terminée : … — à réclamer ! », « Quête réclamée : … — … Nouvelle
  quête : … » (message combiné), « Quête déjà réclamée. », « Quête pas encore terminée. »,
  « Quête verrouillée. », « Quête inconnue. » — soumises au throttle de 0,2 s de `RemoteGuard`
  (un message de complétion peut être absorbé s'il suit immédiatement un autre message).
- Limite : la 5e quête réclamée ne débloque rien (quête 6 « Premier convoi » non incluse).

## Tests

- `tests/unit/QuestRules.test.luau` (4 tests) : définitions et récompenses, normalisation et
  réparation, chaîne complète d'événements et de réclamations, erreurs de réclamation et
  événements invalides.
- `tests/headless/Quest.test.luau` (2 tests) : chaîne réelle 1→5 avec 2 joueurs (embarquement,
  récolte Sporange ignorée / Bois compté, récompense ressources au-delà du plafond de soute,
  hook Tamed, coffre du chemin, secret Forêt par les 3 totems, XP 600 et titre, claims
  idempotents, indépendance des joueurs) et persistance entre deux expéditions sans double
  paiement ni auto-complétion de la quête 3.

## Limites

- Pas d'écran Quêtes ni de bouton « Réclamer » (phase 5), pas de suivi HUD.
- Quête 3 non terminable en jeu tant que les Échos (phase 4) ne déclenchent pas `onTamed`.
- Quêtes 6 à 12, secondaires et quotidiennes hors périmètre de la phase 3.
