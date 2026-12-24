# BLOCK EXPRESS — Phase 7 : multijoueur, convoi et interactions sociales

Référence : GDD partie 2 § 6.10 et § 7. Cette phase livre le tableau des départs, l'embarquement
jusqu'à 8 joueurs, les droits chef/passagers, le bonus de convoi, les compteurs coopératifs, les
émotes, les coups de cœur, les invitations, la gestion des déconnexions, les 8 quais de la gare
et le `RemoteGuard` final. Le monde jouable reste l'île Forêt ; les biomes 2–5 restent hors lot.

## Règles pures (`src/shared`)

- `Game/ConvoyRules.luau` : 8 membres max (1 chef + 7 passagers), embarquement 30 s
  (`BOARDING_SECONDS`), retour d'urgence 8 s (`EMERGENCY_RETURN_SECONDS`), bonus de convoi
  `+5 %` par passager plafonné à `+25 %` (solo `+0 %`, aucun malus), addition avec le bonus de
  rendement du train avant l'arrondi (`totalYieldBonus`), `sanitizeOptions` (`biomeId`,
  `openToAll = true` par défaut, `immediate = false`), `formatEta`. Codes d'erreur
  `EXPEDITION_IN_PROGRESS`, `BIOME_LOCKED`, `BIOME_UNAVAILABLE`.
- `Game/SocialRules.luau` : 4 emotes (`saluer` Saluer 2 s, `coeur` Cœur 2 s, `danser` Danser 3 s,
  `rire` Rire 2 s), rayon de relais 60 studs, cooldown 1 s, clé de jour UTC pure (`dayKey`),
  `ensureSocial`, `canHeart`, `recordHeart`, `addHeartReceived`, `heartsReceived`. Un coup de
  cœur est limité à 1 par joueur, par train et par jour UTC ; le compteur `heartsReceived` est
  purement cosmétique.

## Serveur

- `systems/BoardingService.luau` : possède le roster du convoi (ordre d'embarquement = ordre des
  places), le chef, le biome cible, le compte à rebours d'embarquement, le compte à rebours
  d'urgence, l'ETA de retour et les compteurs coopératifs. API `ExpeditionApi` complétée par
  `context.boarding` : `getMembers`, `getMemberIndex`, `isMember`, `isChief`, `canModifyTrain`,
  `getChief`, `getChiefKey`, `getPassengerCount`, `getBonusPercent`, `getBiomeId`, `getBiomeName`,
  `getBoardingSeconds`, `getStatus`, `requestDeparture`, `joinConvoy`, `count`, `getCounters`,
  `getParticipantKeys`, `getParticipantPlayers`, hooks `onTravelStarted`, `onReturningStarted`,
  `onStationReached`. Remotes validés : `DepartRequest(options)` et `ConvoyJoin`.
  - Tableau des départs : prompt « Lancer le convoi » (défaut Forêt, ouvert à tous, 30 s) et
    prompt « Rejoindre le convoi » actif seulement pendant `Boarding` sans urgence.
  - `openToAll = true` embarque automatiquement tous les joueurs présents ; `false` laisse les
    autres joueurs utiliser `ConvoyJoin` ou le prompt de rejointe pendant l'embarquement.
    `immediate = true` saute les 30 s (transition directe vers `Travel`).
  - Attributs répliqués : `Countdown`, `EmergencyCountdown`, `ReturnEta`, `ChiefName`,
    `ConvoyMembers`, `ConvoyPassengers`, `ConvoyBonusPercent`, `TargetBiomeId`, `BiomeId`,
    `BiomeName`, `CoopHarvests`, `CoopChests`, `CoopSecrets`, `CoopTames`, `CoopHearts`.
  - Déconnexions : un passager retiré met à jour le roster et le bonus (`+5 %` par passager) ;
    le chef parti en `Boarding` déclenche 8 s puis annule le départ (`abortToStation`), en
    `Travel`/`Exploring` déclenche 8 s puis lance `startReturn` (butin conservé), en `Returning`
    le retour continue ; s'il ne reste aucun membre, retour immédiat à la gare.
  - Arrivée en cours d'expédition : le nouveau joueur reste à la gare, reçoit la notification
    « Convoi en voyage — retour dans X s. », voit le prompt « Convoi en voyage » et ne peut ni
    embarquer, ni récolter, ni ouvrir de coffre, ni déclencher le retour.
- `systems/ExpeditionService.luau` : machine à états `Station → Boarding → Travel → Exploring →
  Returning → Station` ; l'embarquement, la téléportation dans les wagons, le filet de sécurité
  en voyage et les statistiques d'expédition ne s'appliquent qu'aux membres du convoi ;
  `rebuildTrainFor` reconstruit le train du chef au départ ; hooks `quest.onBoarded` et
  `quest.onExpeditionCompleted` pour les participants ; les autres joueurs restent à la gare.
- `systems/SocialService.luau` : `EmotePlay` (validation, cooldown 1 s, relais `EmotePlayed` aux
  joueurs à ≤ 60 studs et à l'émetteur, payload `emoteId`, `emote`, `label`, `playerName`,
  `userId`, `duration`), `HeartExposition` (convoi actif requis, wagon `exposition` requis dans
  le plan ou les voitures du train actif, chef seul destinataire, pas d'auto-cœur, membre du
  convoi requis, 1/jour/train, notification du chef avec total, compteur `CoopHearts`),
  `InviteRequest` (`SocialService:PromptGameInvite` en `pcall`, notification de succès/échec).
  Emotes, cœurs et invitations ne donnent aucune puissance.
- `Security/RemoteGuard.luau` (final) : possède `ReplicatedStorage.Remotes`, valide chaque appel
  (8 appels/s/événement/joueur, 6 args max, chaînes ≤ 200 caractères, tables ≤ 16 clés et
  profondeur 2, clés scalaires, nombres finis, types scalaires/table uniquement), regroupement
  par joueur avec nettoyage sur `PlayerRemoving`, erreurs de handler contenues et journalisées,
  notifications de refus limitées aux messages identiques répétés dans la même fenêtre de
  0,2 s (les changements d'état distincts comme embarquement → quête → départ passent).
- Intégrations : `HarvestService` applique le bonus de convoi au rendement de récolte, exige
  l'appartenance au convoi en expédition et incrémente `CoopHarvests`/`CoopChests` ;
  `SecretService` et `CreatureService` exigent l'appartenance et incrémentent
  `CoopSecrets`/`CoopTames` ; `EventService` ne récompense que les membres du convoi (ou tous
  les joueurs si le service est utilisé seul) ; `GardenService` interdit plantation/récolte aux
  passagers hors gare (consultation seulement) ; `ProfileTemplate` ajoute
  `social = { heartDay = "", heartTargets = {}, heartsReceived = 0 }`.
- `World/IslandBuilder.luau` : 8 quais (`Quay`, `Quay_2`…`Quay_8`) avec fanion, panneau de
  numéro, lampadaire et banc ; prompt `JoinConvoyPrompt` sur le tableau des départs.

## Client

- `Controllers/EmoteController.luau` : ScreenGui `BlockExpressEmotes` — bouton « Émotes »
  104 × 46 ancré en bas à droite, panneau `Wheel` avec `Emote_1`…`Emote_4` (Saluer, Cœur,
  Danser, Rire), `HeartButton` « Cœur exposition », `InviteButton` « Inviter des amis » et
  bulle `EmoteBubble` « `<joueur> : <emote>` » masquée après la durée reçue via
  `RenderStepped`. Raccourcis G / D-pad haut protégés par `pcall(UserInputService)` (non
  testables sous FakeRoblox). `init.client.luau` démarre le contrôleur.

## Tests

- Unitaires : `ConvoyRules` (bonus 0/5/10/15/20/25/25/25, plafond, addition, clamp, options
  assainies, ETA), `SocialRules` (4 emotes, rayon, cooldown, clés UTC, quota par joueur/train/
  jour, compteur, réparation des profils), `ProfileTemplate` (bloc `social`). Total :
  182 tests unitaires, 34 suites.
- Headless : `Multiplayer` (8 quais et prompts, embarquement 30 s et départ immédiat,
  `openToAll` true/false, `ConvoyJoin`, droits chef/passagers, `canModifyTrain`, jardin passager
  en lecture seule, convois 2/4/8 joueurs avec rendements 11/12/13, isolation des profils et
  des coffres, compteurs coopératifs, déconnexion d'un passager en embarquement et sur l'île
  avec rechargement du profil sauvegardé, chef qui part en `Boarding`, `Travel`, `Exploring`
  et `Returning`, dernier membre parti, arrivée en cours d'expédition, latence simulée),
  `Social` (relais ≤ 60 studs, cooldown, emotes inconnues, cœur exposition avec/sans wagon,
  auto-cœur, hors convoi, quota journalier et lendemain UTC, `CoopHearts`, invitations succès
  et échec), `RemoteGuard` (limites de payload, refus sans handler, 8 appels/s, reset de
  fenêtre, erreur de handler contenue), `EmoteClient` (UI, clics, remotes réels, bulle et
  masquage, payload malformé, stop/restart). Total : 74 tests headless, 22 suites.
- Suites existantes adaptées : embarquement 30 s, bonus `+5 %` à deux joueurs, comptes de
  quêtes plafonnés à l'objectif, valeurs de rendement et de butin tenant compte du bonus.
- `verify-project` référence les nouveaux modules, tests et ce document ; `stylua`, `selene`
  (0 erreur, 0 avertissement), `luau-lsp` (0 erreur), `run-save`, `run-mock`, builds Rojo,
  `audit-assets` et `node --check` sur le script de la roadmap restent verts.

## Limites connues

- Pas de test Roblox Studio/visuel, tactile, gamepad ou multi-clients réel (pas de PC) :
  l'UI `EmoteController` est vérifiée par tests headless, pas à l'écran ; les raccourcis
  G / D-pad haut ne sont pas exerçables sous FakeRoblox.
- `CraftingService` reste limité au quai (`Station`) pour tous les joueurs, comme en phase 6 :
  le droit « Atelier du convoi » en expédition n'est pas ouvert dans ce lot.
- Biomes 2–5 absents du monde : le tableau des départs n'accepte que la Forêt (les autres
  biomes répondent verrouillé ou indisponible).
- `ProfileTemplate` ajoute `social` ; les profils existants sont complétés par `Migrations`.
