# Tests et vérifications

## 1. Vue d'ensemble

| Type | Commande / workflow | Runtime | Ce qui est vérifié | Connexion Roblox réelle |
| --- | --- | --- | --- | --- |
| Unitaires | `lune run tests/run-unit.luau` | Lune | `Core`, `MapGen`, `RailPath`, `AssetBudget`, `Glb`, `ProfileTemplate`, `Migrations`, `ProfileStoreAdapter`, `TrainService`, `TrainRules`, `TrainViewModel`, `OpenCloud` (transport simulé), `Manifest`, `Files`, garde-fous du CLI | Non |
| Scénario sauvegarde v1 | `lune run tests/run-save.luau` | Lune | Aller-retour profil + redémarrage, migration d'un profil partiel, verrou de session, profil corrompu refusé, flush d'arrêt | Non |
| Mock de bout en bout | `lune run tests/run-mock.luau` | Lune + serveur HTTP local | CLI complet contre un faux Open Cloud (requêtes, polling, logs, rapports, codes de sortie) | Non |
| Boucle serveur headless | `lune run tests/run-headless.luau` | Lune + faux moteur (`tests/headless`) | Point d'entrée serveur réel : gare → embarquement → trajet → île → récolte → retour avec 2 joueurs, gardes serveur, téléportations, reset ; assemblage du train depuis le profil (paliers, couleurs, 7 véhicules) ; modèles procéduraux (locomotive, Maison, Atelier, Stockage), CarEffects, TrainRideController 7 véhicules, TrainScreen v0, 8 joueurs, déconnexion du chef ; statistiques branchées (rendement, soute 150–550, trajet T5 6 s) | Non |
| Vérification projet | `lune run scripts/verify-project.luau` | Lune | Structure, Rojo, version, secrets, garde-fous des workflows | Non |
| Audit des budgets d'assets | `lune run scripts/audit-assets.luau` | Lune | Manifeste `assets/assets-budget.json`, GLB mesurés (triangles, MeshParts), budgets § 4 et § 6 de l'annexe, règle des teintes | Non |
| Qualité | `stylua --check .`, `selene .`, `luau-lsp analyze` | binaires Rokit | Format, lint, types stricts + types Roblox | Non |
| Build | `rojo build ...` (CI) | Rojo | Compilation des lieux `.rbxl` | Non |
| Intégration cloud | workflow `Cloud tests (Luau Execution)` (facultatif, environnement `test` requis) | Roblox (Luau Execution dans le lieu de test) | DataModel réel du lieu construit : modules, `MapBuilder`, `Instance`, `CFrame`, `SpawnLocation` | **Oui** (secrets de test requis ; sans eux, le workflow s'arrête avec un avis) |

Aucun test ne remplace une validation sur un vrai lieu Roblox en jeu (joueurs, réseau, réplication
client-serveur). Le prototype BLOCK EXPRESS phase 1 est couvert côté serveur par le test headless
`tests/run-headless.luau` (§ 4) et par le test unitaire `RailPath` ; le verrouillage client des
joueurs dans le train, le HUD et le rendu doivent encore être essayés dans Roblox Studio
(procédure dans [`BLOCK_EXPRESS/PHASE_1_PROTOTYPE.md`](BLOCK_EXPRESS/PHASE_1_PROTOTYPE.md)).

## 2. Tests unitaires (Lune)

Fichiers : `tests/unit/*.test.luau`. Le runner `tests/run-unit.luau` découvre, trie et exécute tous
les fichiers, affiche PASS/FAIL et quitte avec le code 1 si un test échoue. Il doit être lancé
depuis la racine du dépôt.

Un fichier de test retourne une fonction qui reçoit un objet `t` :

```lua
local ExampleModule = require("../../src/shared/ExampleModule")

return function(t)
	t:test("nom du test", function()
		t:equal(actual, expected)
		t:deepEqual({ 1, 2 }, { 1, 2 })
		t:isTrue(condition)
		local message = t:throws(function()
			ExampleModule.clamp(5, 10, 1)
		end, "minimum must be <= maximum") -- motif Lua optionnel
	end)
end
```

Assertions disponibles (`tests/framework/Test.luau`) : `test`, `equal`, `notEqual`, `isTrue`,
`isFalse`, `isNil`, `deepEqual` (compare récursivement tables et clés, avec détection de cycles),
`throws` (retourne le message d'erreur). Un échec capture la trace (`debug.traceback`).

Couverture actuelle (109 tests au 23/12/2026) :

- `Logger.test` : filtrage par niveau, scopes enfants, format déterministe, cycles.
- `Signal.test` : ordre, `Disconnect`, `Once`, déconnexion pendant `Fire`, `DisconnectAll`.
- `Lifecycle.test` : ordre init/start/stop, validation, ordre des phases, erreurs préfixées,
  agrégation des erreurs de `stop`.
- `MapGen.test` : séquences golden du RNG, déterminisme + empreinte golden de carte, bornes,
  salles non chevauchantes, connectivité (parcours en profondeur), spawns, erreurs de configuration.
- `RailPath.test` (8 tests) : ligne droite (longueur, extrémités, milieu exacts), yaw (+Z, +X, −Z,
  diagonale), bornage des distances, pente verticale, courbe continue paramétrée par longueur d'arc
  (pas de 1 stud, tangente unitaire), déterminisme, rejet des points invalides et des distances
  non finies.
- `OpenCloud.test` : URLs, méthodes, en-têtes, corps JSON, types de contenu, `updateMask`, parsing
  de `versionNumber`, limites de taille, pagination des logs, polling, timeout, erreurs HTTP sans
  fuite de clé, validation des chemins.
- `TrainRules.test` (6 tests) : paliers T0–T5 (wagons, soute, rendement, trajet, couleurs),
  résolution du chargement (possédés, doublons, limite du palier, repli), soute avec Stockage
  (plafond 550), palettes surchargées et assainies, plan des voitures (7 véhicules max).
- `TrainViewModel.test` (5 tests) : panneau TrainScreen v0 (repli T0, formatage palier/wagons,
  statuts par phase, repli des attributs, valeurs invalides).
- `HarvestRules.test` (4 tests) : rendement (palier, événement ×2, entrées invalides), soute
  (ajout, plafond, surplus perdu, ressource inconnue), capacité 150–550, vitesse effective.
- `TrainAssembly.test` (4 tests headless) : assemblage par défaut, paliers/palettes, limites et
  chargements invalides, modèles procéduraux (locomotive, Maison, Atelier, Stockage, pièces
  non-collision et pilotées par `TrainMotion`), CarEffects.
- `Manifest.test` : manifeste JSON, format `sha256sum -c`, SHA-256 connu, écriture de fichiers.
- `Cli.test` : aide, erreurs d'environnement, confirmations `PUBLISH-TEST`/`PUBLISH-PRODUCTION`,
  refus de `run-tests` hors `test`, `configure`, `create-experience`, avertissements `inspect`,
  rapport d'erreur (`state: ERROR` + logs) écrit quand la publication de `run-tests` échoue.

Ajouter un test : copier `templates/test-unit.test.luau` vers `tests/unit/<Nom>.test.luau` et adapter
le `require`. Pour tester du code qui appelle le réseau, injecter un transport factice comme dans
`OpenCloud.test.luau` ; pour tester le CLI, appeler `Cli.run(args, env, { stdout = ..., stderr = ...,
transport = ..., sleep = ... })`.

## 3. Tests mock du CLI (faux Open Cloud local)

`tests/run-mock.luau` démarre un serveur HTTP local (`net.serve` sur `127.0.0.1:38412`, arrêté en fin
de test) qui imite les endpoints documentés utilisés par le CLI. `Cli.run` est appelé avec
`ROBLOX_API_BASE_URL=http://127.0.0.1:38412` et exécute le vrai transport HTTP. Aucune requête ne
sort de la machine.

Vérifié (9 tests) :

- `inspect` (privé silencieux, public → avertissement) ;
- `configure` (deux `PATCH`, `updateMask` et corps JSON) ;
- `publish --mode saved` (octets bruts, `versionType=Saved`, en-têtes) ;
- `publish --mode published` sans confirmation (refus, aucune requête) ;
- mauvaise clé API (HTTP 401 clair, clé absente du message) ;
- `run-tests` heureux : publication du lieu de test, création de tâche (`timeout`, script), 2
  sondages, 2 pages de logs, rapport JSON + logs disque ;
- `run-tests` avec tests en échec : code de sortie 1, logs et rapport conservés ;
- `run-tests` en environnement `production` : refus avant toute requête.

Limite : ce test valide **notre** compréhension des formats documentés, pas le comportement réel de
Roblox. Si Roblox change un format, seuls les tests cloud réels et la CI le détecteront.

## 4. Test headless de la boucle serveur (faux moteur Lune)

`lune run tests/run-headless.luau` exécute les suites `tests/headless/*.test.luau`. Le dossier
contient un faux moteur minimal (`FakeRoblox.luau` : Instances, `CFrame`, `Vector3`, `Color3`,
`Enum`, signaux, `Players`, `RunService.Heartbeat`, `RemoteEvent`, horloge virtuelle), un chargeur
Rojo-like (`ModuleLoader.luau`) et un harnais (`ServerHarness.luau`) qui démarre le **vrai** point
d'entrée `src/server/init.server.luau` (`Diagnostics`, `TrainService`, `ExpeditionService`,
`HarvestService`). Le
test ne touche jamais les internes des services : il agit comme un client ou un exploiteur (signaux
`ProximityPrompt.Triggered`, personnages, attributs `ReplicatedStorage.ExpeditionState`).

`FullLoop.test.luau` (5 tests) vérifie sans moteur Roblox :

- le démarrage serveur : monde gray-box (256 cubes de sol, dock, 3 nœuds, coffre, tableaux), quai
  de la gare (`Quay` : tablier à y = 5,02, bandeau, fanion, panneau, 2 lampadaires, banc), 30
  segments de voie, train (2 voitures, 2 zones `RideZone_*`), `leaderstats` pour les joueurs
  présents et ceux qui rejoignent après le démarrage ;
- les gardes en phase `Station` : récolte et retour refusés avec notification, départ refusé si le
  joueur est trop loin (14,2 > 12 studs), embarquement de tous les joueurs dans des slots distincts
  de la voiture 1, vitesses remises à zéro ;
- le compte à rebours (3 s), le trajet à 60 studs/s (≈ 10 s), l'arrivée en phase `Exploring`,
  l'attribut `TrainDistance` et l'ordre des phases ;
- les règles de récolte : garde de phase et de distance (nœud ≤ 16 studs, coffre ≤ 16 studs),
  budget de 3 coups partagé entre joueurs, nœud assombri puis désactivé, coffre une fois par
  joueur et par expédition, notifications `Remotes.Notify`, totaux `Éclats` / `Coffres` ;
- le retour : refus hors de l'île ou trop loin du tableau, téléportation des deux joueurs dans le
  train côté île, trajet inverse, `snapTo(0)` et phase `Station` ; puis une deuxième expédition qui
  réinitialise nœuds, couleurs, prompts et coffre tout en gardant les compteurs.

`TrainAssembly.test.luau` (3 tests) construit le train avec le vrai `TrainAssembler` dans le faux
moteur : train T0 par défaut (2 voitures, 8 slots, couleurs et attributs), profil T5 avec 6
voitures et palette personnalisée (couleurs de locomotive, de voiture, attributs, 6e voiture à
z = −84,5, remplacement de l'`ActiveTrain` existant), plafond de palier et repli sur les wagons
possédés. `FullLoop.test.luau` vérifie aussi `TrainTier` / `TrainWagons` au démarrage et que le
train reconstruit au départ reste suivi par la boucle complète.

`TrainClient.test.luau` (5 tests) exerce le client dans le faux moteur : `TrainRideController`
(voiture 6 portée pendant que le train roule, marche à travers les 6 voitures, relâchement à
l'arrivée et hors volume), 8 joueurs placés dans les 24 slots des 7 véhicules, et `TrainScreen`
v0 (bouton, textes, phase, fermeture, cycle de vie, repli sans train). `TrainAssembly.test.luau`
couvre aussi `CarEffects` (28 roues, émetteurs, débits, attributs). `FullLoop.test.luau` ajoute
8 joueurs avec déconnexion du chef en trajet et le replacement d'un joueur expulsé du train.

Limites : ces tests valident la **logique serveur et client simulée** exécutée dans un faux
moteur (pas de physique Humanoid, pas de rendu, pas de réplication réelle, ni de HUD visuel). Ils
ne remplacent pas un essai dans Roblox Studio ni les tests cloud (§ 6).

## 5. Vérification du projet

`scripts/verify-project.luau` (179 contrôles) échoue si :

- un fichier requis manque (`rokit.toml`, workflows, projets Rojo, points d'entrée…) ;
- `VERSION` n'est pas au format `x.y.z` ou diverge de `wally.toml` ;
- un `$path` obligatoire d'un projet Rojo n'existe pas, un dossier de `src/` n'est pas mappé, ou
  `test.project.json` n'inclut pas tous les chemins du projet de jeu ;
- un secret connu est détecté (cookie de session Roblox, jetons GitHub, clé AWS, bloc de clé privée,
  valeur `x-api-key` en dur), ou un fichier `.env*` existe ;
- une action tierce d'un workflow n'est pas épinglée par SHA de 40 caractères, ou
  `pull_request_target` est utilisé ;
- un garde-fou de workflow est affaibli : déclencheur non manuel sur `publish-production.yml`,
  absence d'`environment: production`, de `PUBLISH-PRODUCTION`, de `PUBLISH-TEST`, de `--draft`,
  d'appel CI préalable, de vérification `sha256sum`, ou appel du CLI Open Cloud depuis `backup.yml`
  ou `prepare-release.yml` ;
- la séparation test/production est affaiblie : `ci.yml` ne doit dépendre d'aucune variable ni
  secret Roblox ; `cloud-tests.yml` doit lire uniquement `vars.ROBLOX_TEST_*` et
  `secrets.ROBLOX_API_KEY`, ne jamais lire de variable `ROBLOX_PRODUCTION_*` ni
  `secrets.API_KEYS`, et ignorer le job cloud quand la configuration manque ;
  `publish-production.yml` doit lire `vars.ROBLOX_PRODUCTION_*` et `secrets.ROBLOX_API_KEY`,
  utiliser `deploy/production` par défaut, ne jamais lire de configuration `ROBLOX_TEST_*` ni
  `secrets.API_KEYS` ; `prepare-deployment.yml` doit être manuel, appeler `ci.yml`, mettre à jour
  `deploy/production` et ne lire aucune variable ni secret Roblox ; `backup.yml` et
  `prepare-release.yml` ne doivent lire aucune variable ni secret Roblox.

Le fichier lui-même est exclu de l'analyse de secrets (il contient les motifs de détection).

**Contrôles BLOCK EXPRESS (présents).** La CI exécute `lune run scripts/audit-assets.luau`, les
tests unitaires (`tests/unit/*.test.luau`, dont `AssetBudget.test.luau`) et le scénario de
sauvegarde `lune run tests/run-save.luau`.

- `assets/assets-budget.json` (suivi Git) est le manifeste des assets : catégorie, source, GLB,
triangles, MeshParts, teintes par face, couleurs, taille, notes. `scripts/build-asset.luau` met à
jour ses champs mesurés après chaque rebuild.
- `scripts/audit-assets.luau` lit le manifeste, ouvre chaque GLB déclaré (`scripts/lib/Glb.luau`),
mesure triangles et primitives (= MeshParts), vérifie que le manifeste correspond au GLB, puis
applique les budgets de l'annexe (`src/shared/Game/AssetBudget.luau`) : dépassement du maximum ou
du nombre de MeshParts = erreur, dépassement de la cible = avertissement, règle des teintes
(4 par défaut, 2 pour un petit décor ≤ 80 triangles, 1 pour un placeholder, 16 pour la liste
fermée des assets héros) = erreur. Il contrôle aussi les scènes déclarées dans `scenes`
(forfait avatar 2 000 triangles, plafond mobile strict, cible en avertissement). Code de sortie 1
en cas d'erreur, 0 sinon.
- Tests couverts : table des budgets conforme à l'annexe, coffre réel du dépôt (132 triangles,
1 MeshPart, `COLOR_0`) valide sans avertissement, dépassements cible/max/MeshParts, écart
manifeste/GLB, règles de teintes, budgets de scènes, rejet des GLB invalides.
- Limite actuelle : le manifeste ne déclare que le coffre (prototype en couleurs par sommet ;
4 teintes par face déclarées comme cible d'atlas, à venir en phase 8). Aucune scène n'est encore
déclarée : le contrôle des scènes s'activera avec la génération de carte.

**Sauvegarde v1 (phase 2).** Voir [`BLOCK_EXPRESS/SAVE_V1.md`](BLOCK_EXPRESS/SAVE_V1.md).

- Tests unitaires : `ProfileTemplate` (3), `Migrations` (6), `ProfileStoreAdapter` (7),
`TrainService` (7), soit 23 tests de plus dans `tests/run-unit.luau` (103 au total).
- `tests/run-save.luau` : scénario de bout en bout (31 vérifications) sur le magasin mémoire —
sauvegarde immédiate, redémarrage, migration d'un profil partiel, verrou de session partagé,
profil corrompu refusé sans écrasement, flush d'arrêt.
- `tests/run-headless.luau` démarre le vrai serveur avec `TrainService` : les profils des joueurs
présents sont chargés depuis le magasin mémoire au démarrage, sans casser la boucle de la phase 1.
- ProfileStore est épinglé dans `wally.toml` (`lm-loleris/profilestore@1.0.3`, `ServerPackages`) ;
en Studio le service utilise `store.Mock`, en production le verrou de session natif. Le chemin
DataStore réel reste à valider dans Roblox Studio (pas de PC dans le cloud).
- Limites : `ReceiptStore` et écran de chargement ne sont pas encore faits (tâches suivantes de
la phase 2).

**Assemblage du train (phase 2).** Voir [`BLOCK_EXPRESS/TRAIN_ASSEMBLY.md`](BLOCK_EXPRESS/TRAIN_ASSEMBLY.md).

- `TrainRules.test.luau` (6 tests) : paliers T0–T5, soute, rendement, trajet, chargement, palettes
  et plan des voitures ; `TrainAssembly.test.luau` (3 tests headless) : assemblage réel du modèle,
  couleurs, attributs, 6 voitures + locomotive, plafonds et replis.
- `ExpeditionService` reconstruit le train depuis le profil du chef au départ et publie
  `TrainTier` / `TrainWagons` ; le harnais headless lit toujours l'`ActiveTrain` courant.
- Limites : coques de voitures génériques (les modèles détaillés restent à faire), statistiques
  exposées mais pas encore branchées sur la récolte, la soute ou le trajet ; pas d'écran d'achat
  de palier.

**TrainScreen v0, CarEffects, TrainRideController 7 véhicules (phase 2).** Voir
[`BLOCK_EXPRESS/TRAIN_CLIENT.md`](BLOCK_EXPRESS/TRAIN_CLIENT.md).

- `TrainViewModel.test.luau` (5 tests) ; `TrainClient.test.luau` (5 tests headless) ;
  `TrainAssembly.test.luau` (1 test CarEffects) ; `FullLoop.test.luau` (2 tests : 8 joueurs,
  déconnexion du chef, joueur replacé dans le train).
- Le faux moteur gère désormais `RenderStepped`, `PlayerGui`, `LocalPlayer`, `UDim2`, `Vector2`,
  `UDim`, les classes GUI et `ParticleEmitter`.
- Limites : pas de test visuel ni multi-clients réel dans Roblox Studio ; TrainScreen v0 en
  lecture seule ; CarEffects sans sons.

## 6. Tests cloud via Luau Execution

### Prérequis facultatif

Sans expérience de test séparée, `cloud-tests.yml` reste utilisable : il exécute la CI, constate
que `vars.ROBLOX_TEST_UNIVERSE_ID`, `vars.ROBLOX_TEST_PLACE_ID` ou le secret d'environnement
`secrets.ROBLOX_API_KEY` manquent, affiche « Cloud tests skipped » dans le résumé et s'arrête sans
aucune requête Roblox ni identifiant inventé. Pour activer les tests cloud plus tard : créer une
expérience de test séparée, puis ajouter ces trois valeurs dans l'environnement GitHub `test`
(secret `ROBLOX_API_KEY` défini dans `test`, jamais au niveau du dépôt ; `docs/SETUP.md` § 4-5).

### Fonctionnement

1. `cloud-tests.yml` (manuel, confirmation `PUBLISH-TEST`) vérifie la référence `main`, contrôle la
   configuration `test` puis, si elle est complète, télécharge l'artefact `build`.
2. Le CLI publie `test-place.rbxl` sur le **lieu de test** (`versionType=Published`) et récupère le
   numéro de version.
3. Le CLI crée une tâche Luau Execution sur cette version avec ce script :

   ```lua
   local ServerStorage = game:GetService("ServerStorage")
   local tests = ServerStorage:WaitForChild("CloudTests")
   local run = require(tests:WaitForChild("Run"))
   return run()
   ```

4. `ServerStorage.CloudTests.Run` exécute chaque ModuleScript de `CloudTests.suites`, imprime
   PASS/FAIL, et retourne un résumé JSON :

   ```json
   {
     "total": 5,
     "passed": 5,
     "failed": 0,
     "suites": [
       { "suite": "MapBuilder", "passed": 2, "failed": 0 },
       { "suite": "Smoke", "passed": 3, "failed": 0 }
     ]
   }
   ```

5. Le CLI sonde la tâche jusqu'à un état terminal, récupère toutes les pages de logs, les imprime et
   les archive :
   - `cloud-tests.log` : métadonnées + logs de la tâche ;
   - `cloud-test-report.json` : environnement, IDs, version du lieu, `taskPath`, `state`, `error`,
     `summary`, `logs`, date de génération.
   - Si la publication ou la création de tâche échoue avant la fin, le CLI écrit quand même ces deux
     fichiers avec `state: "ERROR"`, `error.code: "CLI_ERROR"` et le message ; `cloud-tests.log`
     contient la ligne `error=...`.

6. Le job écrit un résumé dans `GITHUB_STEP_SUMMARY` (état, version, tests passés/échoués, erreur)
   puis téléverse `build/reports` en artefact `cloud-test-report` avec `if: always()`.
7. Code de sortie : 0 seulement si `state == "COMPLETE"`, résumé présent et `failed == 0`.

### Suites fournies

- `tests/cloud/suites/Smoke.luau` : chargement de `ReplicatedStorage.Shared`, exécution de `Logger`,
  `Signal`, `Lifecycle` dans le DataModel, présence des modules serveur dans le lieu.
- `tests/cloud/suites/MapBuilder.luau` : génération d'une carte, `MapBuilder.build` dans un dossier
  temporaire de `ServerStorage`, vérification des nombres de Parts/SpawnLocations, positions,
  attributs, nettoyage, et rejet d'une tuile inconnue.

### Ajouter une suite cloud

Créer `tests/cloud/suites/<Nom>.luau` :

```lua
local ReplicatedStorage = game:GetService("ReplicatedStorage")

return function(t)
	t:test("mon comportement Roblox", function()
		local MapGen = require(ReplicatedStorage.Shared.MapGen)
		local data = MapGen.generate({ seed = 1, width = 16, height = 16 })
		t:isTrue(#data.spawns >= 1)
	end)
end
```

Le fichier est automatiquement inclus dans `test.project.json` et découvert par `Run.luau`. Les
suites ne sont **pas** dans le lieu de production (`default.project.json`).

### Limites Luau Execution (documentation officielle)

- Durée maximale d'un script : 5 minutes (notre workflow passe `--timeout 240s`).
- 10 tâches non terminées par lieu au maximum ; une tâche en timeout côté CLI peut continuer côté
  Roblox (rétention 24 h).
- Script et résultats sérialisés : 4 Mo ; logs conservés : 450 Ko (tronqués au-delà).
- Les modifications du DataModel faites par la tâche ne persistent pas ; les valeurs non JSON
  reviennent à `null`.
- Les tests cloud publient le lieu de **test** : ne les lancez jamais avec des secrets de production
  (le CLI refuserait, mais vérifiez aussi les valeurs `ROBLOX_TEST_*` et le secret `ROBLOX_API_KEY`
  définis dans l'environnement `test`, jamais au niveau du dépôt).

### Déboguer un échec cloud

1. Ouvrir l'artefact `cloud-test-report` du run GitHub.
2. Lire `cloud-tests.log` : chaque test en échec imprime `FAIL <nom> :: <message>`.
3. Si `state` vaut `FAILED` : le script n'a pas pu s'exécuter jusqu'au bout (erreur de chargement,
   timeout, erreur de script). `error.code` et `error.message` figurent dans le rapport.
4. Si la tâche est `COMPLETE` mais `failed > 0` : lire les noms de tests et rejouer localement ce
   qui est testable (partie pure sous Lune), corriger, puis relancer `cloud-tests`.
5. Si le résumé est absent : vérifier que `CloudTests.Run` retourne bien une table (pas `nil`) et
   que `tests/cloud` + `tests/framework` sont mappés dans `test.project.json`.

## 7. Ce qui ne peut pas être testé sans identifiants Roblox

- La validité réelle des clés API, des scopes et des IDs (401/403/404).
- La publication effective d'un lieu et le numéro de version retourné.
- L'endpoint expérimental de création d'expérience.
- Le comportement réel de Luau Execution (états, logs, sérialisation des résultats).
- L'exécution des workflows qui utilisent ces identifiants : `cloud-tests.yml`,
  `publish-production.yml` (approbation et publication) et `prepare-release.yml` (release
  brouillon).

La CI `ci.yml` est verte sur GitHub Actions (`main` et `develop`) et la sauvegarde `backup.yml` a
été exécutée manuellement avec succès. Le chemin « non configuré » de `cloud-tests.yml` a été
vérifié sur GitHub Actions le 23/12/2026 (`main`, run `51352427013`) : CI verte, avis « Cloud tests
skipped », job `cloud-tests` ignoré (`skipped`), aucune requête Roblox. Ces éléments restent
marqués « non vérifiés en conditions réelles » tant que la procédure de `docs/SETUP.md` (§ 7) n'a
pas été exécutée avec de vrais secrets.
