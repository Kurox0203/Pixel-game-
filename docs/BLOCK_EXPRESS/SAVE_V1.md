# BLOCK EXPRESS — Sauvegarde v1 (phase 2)

Sauvegarde des profils joueurs pour la phase 2 « Premier train » : schéma v1, migrations,
adaptateur ProfileStore (avec repli mémoire), et service serveur `TrainService` branché dans le
démarrage du serveur. Références : GDD partie 2 § 6.11 (schéma et règles) et GDD partie 3 § 9.4
(DataStore).

## Fichiers

| Fichier | Rôle |
| --- | --- |
| `src/server/Data/ProfileTemplate.luau` | Schéma v1 et fabrique `new()` : 20 ressources à 0, 6 wagons (Maison et Atelier possédés N1, les 4 autres verrouillés), chargement `{ "Maison", "Atelier" }`, 4 parcelles de jardin, quêtes, cosmétiques, stats… |
| `src/server/Data/Migrations.luau` | `migrate(raw, template, options)` : remplissage des champs manquants, nettoyage des types/valeurs, étapes séquentielles `v1 → v2 → …`, refus d'un schéma plus récent ou de données non-table. |
| `src/server/Data/ProfileStoreAdapter.luau` | Sessions de profil : chargement, migration, sauvegarde immédiate, balayage d'autosave, libération, arrêt ; journalisation sans clé ni identifiant joueur ; magasin mémoire intégré pour les tests, le headless et le repli Studio. |
| `src/server/systems/TrainService.luau` | Cycle de vie serveur (`init`, `start`, `stop`) et runtime pur testable sous Lune (`newRuntime`) : un profil par joueur, jamais de profil vide, sauvegarde immédiate après mutation, autosave toutes les 180 s, flush à la déconnexion et au `BindToClose`. |
| `tests/unit/ProfileTemplate.test.luau` | 3 tests : schéma complet, isolation des tables, taille JSON < 50 Ko. |
| `tests/unit/Migrations.test.luau` | 6 tests : profil neuf, champs manquants, valeurs invalides, schéma plus récent refusé, étapes séquentielles, entrées non modifiées. |
| `tests/unit/ProfileStoreAdapter.test.luau` | 7 tests : aller-retour, migration, échecs du magasin et de sauvegarde, fin de session externe, mode mock ProfileStore, délai d'arrêt. |
| `tests/unit/TrainService.test.luau` | 7 tests : chargement, doublons et erreurs, sauvegarde immédiate, autosave, déconnexion, arrêt, rechargement après redémarrage, profil corrompu. |
| `tests/run-save.luau` | Scénario de bout en bout (31 vérifications) exécuté par la CI : redémarrage, migration, verrou de session, profil corrompu, flush d'arrêt. |

## Dépendance ProfileStore

`wally.toml` épingle la bibliothèque ProfileStore :

```toml
[server-dependencies]
ProfileStore = "lm-loleris/profilestore@1.0.3"
```

`wally install` (déjà exécuté par l'action `setup` de la CI) crée `ServerPackages/ProfileStore.lua`
(ignoré par Git, inclus dans le build Rojo quand il est présent). `TrainService.init` la charge
depuis `ServerScriptService.ServerPackages.ProfileStore` :

- **Production** : `ProfileStore.New("PlayerProfiles", template)` avec verrou de session natif ;
- **Studio** (`RunService:IsStudio()`) ou mode mock : `store.Mock`, aucun accès aux clés réelles ;
- **Bibliothèque absente** (tests headless, CI sans package) : magasin mémoire intégré, même API
  utile (`StartSessionAsync`, `Data`, `Reconcile`, `Save`, `EndSession`, `AddUserId`,
  `OnSessionEnd`).

## Cycle de vie d'un profil

1. `PlayerAdded` (et joueurs déjà présents au démarrage) : clé `Player_<UserId>`.
   `ProfileStore:StartSessionAsync` → `AddUserId` (RGPD) → `Reconcile` → `Migrations.migrate`.
2. Si le chargement échoue, si la migration échoue ou si un autre serveur tient la session, le
   joueur est expulsé avec un message (« Réessaie dans quelques instants ») ; aucun profil vide
   n'est attribué et les données corrompues ne sont pas écrasées.
3. `TrainService.updateProfile` exécute une mutation puis sauvegarde immédiatement (achat, fin
   d'expédition, amélioration).
4. Autosave : balayage `saveAll()` toutes les 180 s (`RunService.Heartbeat`).
5. `PlayerRemoving` : sauvegarde finale et libération (`EndSession`).
6. `BindToClose` : `runtime:shutdown()` libère tous les profils ; le rapport indique
   `timedOut` si la durée dépasse 25 s (seuil GDD).
7. Session terminée par ProfileStore (vol de session, incident) : la session locale est oubliée et
   le joueur est expulsé par l'enveloppe Roblox ; le hook `onSessionEnd(key)` reste testable.

## Runtime pur (`TrainService.newRuntime`)

| Méthode | Effet |
| --- | --- |
| `addPlayer(key, userId)` | charge le profil ; renvoie `(ok, raison)` (`closed`, `invalid_key`, `already_loaded`, `unavailable`, `migration_failed`…) |
| `removePlayer(key)` | sauvegarde finale et libère le profil |
| `getProfile(key)` | table du profil chargé, ou `nil` |
| `saveProfile(key)` | sauvegarde immédiate |
| `updateProfile(key, mutate)` | mutation protégée + sauvegarde immédiate ; renvoie `(ok, raison)` |
| `getTrain(key)` | instantané `{ tier, loadout, wagons }` du train (copie, pas de référence) |
| `autosave()` | sauvegarde tous les profils chargés (`{ attempted, saved, failed }`) |
| `shutdown()` | libère tous les profils et ferme le runtime |
| `handleSessionEnd(key)` | retire le joueur et appelle le hook `onSessionEnd` |

Le service est enregistré dans `src/server/init.server.luau` avant `ExpeditionService`.

## Vérifier

```bash
lune run tests/run-unit.luau     # 103 tests, dont 23 pour la sauvegarde
lune run tests/run-save.luau     # scénario sauvegarde v1 : 31 vérifications
lune run tests/run-headless.luau # démarrage réel du serveur avec TrainService (5 tests)
```

## Limites connues (v1)

- Le train est reconstruit depuis le profil au départ de l'expédition (voir
  [`TRAIN_ASSEMBLY.md`](TRAIN_ASSEMBLY.md)) ; les modèles détaillés de voitures et l'écran de
  chargement restent à faire.
- Pas de `ReceiptStore` ni d'achats, pas encore de `TrainScreen`.
- Le chemin DataStore réel (ProfileStore en production) n'a pas été exécuté dans Roblox Studio
  (pas de PC disponible) ; seul le backend mémoire et le mode mock sont testés ici.
- Le délai de chargement de 20 s s'appuie sur le timeout interne de ProfileStore ; le budget
  d'arrêt de 25 s est mesuré et signalé (`timedOut`), sans interruption brutale des sauvegardes.
