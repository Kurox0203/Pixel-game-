# BLOCK EXPRESS — Écran Quêtes et audio

Référence : phase 6 (écran Quêtes / bouton Réclamer) et phase 8 (sons d'UI et d'ambiance), GDD
partie 2 § 6.6 et GDD partie 4. Prototype jouable sans asset téléversé : les sons utilisent les
`rbxasset://sounds/...` de test de Roblox tant que les WAV générés ne sont pas importés.

## Écran Quêtes (client)

- `src/shared/Game/QuestViewModel.luau` (pur) : `buildPayload(line, defs, xp, rewardFormatter)`
  construit le payload réseau (id, order, name, description, state, progress, total, rewardText)
  trié par ordre ; `fromPayload(payload)` assainit les données (état inconnu → verrouillée,
  nombres non finis → 0, progression bornée), calcule les libellés (`Verrouillée`, `En cours`,
  `À réclamer`, `Réclamée`), `progressText` (`3/10`), `claimable`, `claimableCount`,
  `activeCount`, `xpText` et le message d'aide.
- `src/server/systems/QuestService.luau` : événements `QuestSync` (serveur → client, payload
  complet), `QuestRequest` (client → serveur, renvoie le payload) et `QuestClaim` (client →
  serveur, id validé : chaîne non vide ≤ 64 caractères, puis `claim` idempotent). Le payload est
  poussé après chaque `applyEvent` qui change la ligne et après chaque `claim` (succès ou échec),
  jamais au démarrage du serveur (pas de notification au boot). Les récompenses viennent du
  serveur (`rewardText`).
- `src/client/Screens/QuestScreen.luau` : bouton `ToggleButton` « Quêtes » 132 × 46 px à
  `(156, -16)` en bas à gauche (à côté du bouton Train), panneau 360 × 480 avec 5 lignes
  (`QuestRow_1..5` : nom, état, description, progression, récompense, bouton `Claim` 90 × 44).
  Badge `Quêtes (n)` quand n quêtes sont à réclamer. Clic → `QuestClaim` ; le serveur reste
  autoritaire, l'écran ne fait que réafficher le `QuestSync` reçu. Raccourci Q sur PC (branché
  si `UserInputService` est disponible, facultatif). Touches tactiles ≥ 44 px ; boutons standard
  compatibles gamepad. Rafraîchissement local toutes les 0,2 s quand le panneau est ouvert.
- `src/client/init.client.luau` démarre `AudioController` puis `QuestScreen.new(audio)`.

## Audio

- `src/shared/Game/AudioDefs.luau` (pur) : 21 cues typés (`ui_click`, `ui_open`,
  `quest_complete`, `quest_claim`, `harvest`, `chest`, `totem`, `secret_solved`,
  `event_warning`, `event_active`, `event_ending`, `echo_discovered`, `echo_curious`,
  `echo_leave`, `echo_tame`, `echo_cry_common`, `echo_cry_rare`, `echo_cry_epic`,
  `echo_cry_legendary`, `train_whistle`, `ambience_foret`) avec `file`, `testAssetId`
  (`rbxasset://sounds/electronicpingshort.wav`, `switch3.wav`, `clickfast.wav`), volume, vitesse,
  durée, distance max (0 = local/global) et boucle.
- `src/server/systems/AudioService.luau` : possède le RemoteEvent `AudioCue`, expose
  `context.audio:play(cue, position?)` (tous les joueurs) et `playFor(player, cue)`, throttle
  50 ms par cue. Enregistré après `ExpeditionService` et avant `HarvestService`.
  Cues émis : récolte et coffre (`HarvestService`), totem activé et secret résolu
  (`SecretService`), alerte / début / fin de Pluie de spores (`EventService`), quête terminée et
  récompense réclamée (`QuestService`), départ du train et ambiance Forêt à l'arrivée
  (`ExpeditionService`), découverte / curieux / départ / apprivoisement / cris par rareté
  (`CreatureService`, déjà branché au lot Échos).
- `src/client/Controllers/AudioController.luau` : écoute `Remotes.AudioCue`, crée un `Sound`
  sous `SoundService` avec le `testAssetId`, joue, limite à 24 sons actifs (supprime le plus
  ancien), garde une seule instance bouclée pour `ambience_foret`, throttle 30 ms. API
  `start`, `stop`, `playCue(cue, position?)`, `lastCue`, `getSoundCount`. Les cues locaux (UI)
  sont joués directement par les écrans ; `position` est transmis mais la spatialisation 3D
  reste à brancher en phase 8.

## Assets audio générés

- `scripts/generate-audio.py` (Python stdlib uniquement) : synthétise 21 WAV courts 16 bits mono
  22 050 Hz (total ≈ 470 Ko) dans `assets/BLOCK_EXPRESS/audio/` et écrit
  `audio-manifest.json` (cue, file, duration, sampleRate, channels, bits, peak, category,
  description). Relancer : `python3 scripts/generate-audio.py`.
- Utilisation en jeu : `AudioDefs.testAssetId` (sons built-in Roblox) tant que l'upload réel
  n'est pas fait. Étape bloquée sans PC/Studio : importer les WAV via Asset Manager, créer les
  SoundIds `rbxassetid://...` et remplacer `testAssetId` dans `AudioDefs` (le champ `file` et le
  manifeste restent la référence). Aucun asset externe n'est requis pour tester.

## Tests

- `tests/unit/QuestViewModel.test.luau` (3) : payload, libellés, progression bornée, badge,
  assainissement (NaN, valeurs extrêmes, états inconnus), ligne Forêt réelle embarquement →
  réclamation → quête 2 active.
- `tests/unit/AudioDefs.test.luau` (2) : 21 définitions valides et uniques, manifeste aligné,
  en-têtes RIFF/WAVE PCM 16 bits mono 22 050 Hz, durée et peak de chaque fichier.
- `tests/headless/QuestClient.test.luau` (2) : bouton 132 × 46, ouverture/fermeture, 5 lignes,
  sync serveur réel, `QuestClaim` → réclamation → XP 50, badge, quête 2 active, double-clic et
  appels forgés sans effet.
- `tests/headless/Audio.test.luau` (2) : AudioController (Sound créé avec le bon asset, boucle
  unique, payloads inconnus/malformés/autre joueur ignorés, throttle, stop) et bus serveur réel
  (quête, sifflet, ambiance, récolte, coffre, totems, secret, événements).
- `tests/headless/FakeRoblox.luau` : ajoute `Sound`/`SoundService`, `RemoteEvent.OnClientEvent`
  et `FireServer` (destiné au `LocalPlayer`), `clientEvents` séparé des notifications `Notify`.

## Limites connues

- Les sons de test Roblox sont génériques ; les WAV générés sont des tonalités simples à
  uploader. Pas de spatialisation 3D ni de mixage final (phase 8).
- Pas de test visuel Studio ni mobile (pas de PC/appareils).
- L'écran Quêtes couvre maintenant les 12 quêtes de ligne, les 5 secondaires, les 3 quotidiennes
  et l'overlay de récompense quotidienne ; l'écran Bestiaire dédié et UpgradeScreen sont livrés
  en phase 6 (voir PHASE6_PROGRESSION.md).
