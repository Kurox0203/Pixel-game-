# Développement

## 1. Structure et mapping Rojo

| Chemin source | Emplacement Roblox | Type |
| --- | --- | --- |
| `src/server/init.server.luau` | `ServerScriptService.Server` | Script |
| `src/server/systems/*.luau` | enfants de `Server` (`Server.systems.<Nom>`) | ModuleScript |
| `src/server/World/*`, `src/server/Train/*`, `src/server/Security/*` | `Server.World.*`, `Server.Train.*`, `Server.Security.*` | ModuleScripts |
| `src/client/init.client.luau` | `StarterPlayer.StarterPlayerScripts.Client` | LocalScript |
| `src/client/Controllers/*`, `src/client/Screens/*` | `Client.Controllers.*`, `Client.Screens.*` | ModuleScripts |
| `src/shared/init.luau` | `ReplicatedStorage.Shared` | ModuleScript |
| `src/shared/Core/*` | `ReplicatedStorage.Shared.Core.*` | ModuleScripts |
| `src/shared/MapGen/init.luau` | `ReplicatedStorage.Shared.MapGen` | ModuleScript |
| `src/shared/Game/RailPath.luau`, `src/shared/Config/GameConfig.luau` | `ReplicatedStorage.Shared.Game.*`, `Shared.Config.*` | ModuleScripts (Luau pur) |
| `src/assets/**` | `ReplicatedStorage.Assets` | Modèles, images, sons |
| `Packages`, `DevPackages`, `ServerPackages` | `ReplicatedStorage` / `ServerScriptService` | Dossiers Wally (optionnels) |

Un dossier contenant `init.luau`, `init.server.luau` ou `init.client.luau` devient l'instance Rojo
du même nom. `default.project.json` construit le lieu de jeu ; `test.project.json` ajoute
`ServerStorage.CloudTests` (`tests/cloud`) et `ServerStorage.TestFramework` (`tests/framework`).

Tout nouveau dossier sous `src/` doit être mappé dans les deux projets : `scripts/verify-project.luau`
échoue sinon.

## 2. Conventions

- Luau strict (`--!strict`, `.luaurc` en `languageMode: strict`) dans `src/`. La CI analyse `src`
  avec luau-lsp et les types Roblox téléchargés pour la version 1.71.0.
- `src/shared/Core`, `src/shared/MapGen`, `src/shared/Game/RailPath` et `src/shared/Config/GameConfig`
  sont du **Luau pur** : aucune API Roblox (`Instance`, `game`, `task`, `script`…). C'est ce qui
  permet de les tester sous Lune (`Config/GameConfig` n'a pas encore de test dédié : il ne contient
  que des constantes).
- Un module Rojo utilise `script.Parent...` / `ReplicatedStorage.Shared...` pour ses `require`.
  Un module partagé testé sous Lune ne doit donc pas dépendre d'un autre module via `script` :
  soit il est autonome (comme `MapGen`), soit il est testé dans le lieu de test.
- Formatage : StyLua (`tabs`, largeur 120, guillemets doubles). Lint : Selene (`std = "roblox"`).
- Nommage : dossiers et modules en PascalCase (`Logger.luau`, `MapGen/`), fichiers de configuration
  et scripts en minuscules.
- Journalisation via `Logger` (`logger.info("message", { champ = valeur })`). Les méthodes de
  `Logger` s'appellent avec un point (`logger.info`), pas deux-points.
- `Signal` et `Lifecycle` s'appellent avec deux-points (`signal:Connect(fn)`, `lifecycle:register(s)`).

## 3. Boucle de développement

```bash
# après modification
stylua .                                    # ou stylua --check .
selene .
lune run scripts/verify-project.luau
lune run scripts/audit-assets.luau
lune run tests/run-unit.luau
lune run tests/run-save.luau               # scénario sauvegarde v1 (profils, migrations, TrainService)
lune run tests/run-mock.luau                # si scripts/cloud ou scripts/lib changent
lune run tests/run-headless.luau            # boucle serveur BLOCK EXPRESS (faux moteur Lune)
rojo build default.project.json --output build/place.rbxl
rojo build test.project.json --output build/test-place.rbxl
```

Branches : `develop` pour l'intégration, `main` pour la version stable, branches de fonctionnalité
depuis `develop`. Voir `docs/VERSIONING.md`.

## 4. Ajouter un système serveur

1. Copier `templates/system.server.luau` vers `src/server/systems/<Nom>.luau`.
2. Définir `name` (unique), `init(context)`, `start(context)`, `stop(context)` (tous optionnels sauf
   `name`).
3. L'enregistrer dans `src/server/init.server.luau` :

   ```lua
   local MonSysteme = require(script.systems.MonSysteme)
   lifecycle:register(MonSysteme)
   ```

4. Le contexte partagé (`context.logger`, `context.placeId`, plus vos références) est créé dans
   `init.server.luau`. `Lifecycle` appelle `init` puis `start` dans l'ordre d'enregistrement et
   `stop` en ordre inverse. Une erreur est préfixée par `System '<nom>' failed during <phase>`.
   Si un `stop` échoue, les autres systèmes sont quand même arrêtés puis l'erreur agrégée est levée.

Le système d'infrastructure `Diagnostics` sert d'exemple : il journalise `placeId`, `jobId` et
`studio` au démarrage.

## 5. Client et interfaces

`src/client/init.client.luau` est le point d'entrée client. Pour une interface construite en code :

1. Copier `templates/ui-component.luau` vers `src/client/ui/<Nom>.luau`.
2. Le composant expose `create(playerGui, props)` et retourne le `ScreenGui` créé ; conservez
   `Destroy()` comme chemin de nettoyage.
3. Monter le composant depuis un script client :

   ```lua
   local Players = game:GetService("Players")
   local UiComponent = require(script.ui.ExamplePanel)
   local screen = UiComponent.create(Players.LocalPlayer:WaitForChild("PlayerGui"), { title = "Mon panneau" })
   -- plus tard : screen:Destroy()
   ```

Les assets statiques (modèles `.rbxm`, images) vont dans `src/assets/` et sont accessibles via
`ReplicatedStorage.Assets`. Évitez les gros fichiers binaires dans Git : aucun stockage LFS n'est
configuré.

## 6. Module partagé et test unitaire

1. Copier `templates/module.luau` vers `src/shared/<Nom>.luau` (Luau pur si possible).
2. Copier `templates/test-unit.test.luau` vers `tests/unit/<Nom>.test.luau`, adapter le `require`
   vers `../../src/shared/<Nom>` et les assertions.
3. `lune run tests/run-unit.luau` découvre automatiquement les fichiers `*.test.luau`.

Pour exposer le module dans `Shared`, ajoutez-le à `src/shared/init.luau` ou requirez-le directement
(`ReplicatedStorage.Shared.<Nom>`).

## 7. Cartes procédurales

### Données (`src/shared/MapGen`)

`MapGen.generate(config)` est déterministe : même configuration + même graine ⇒ même carte.

| Option | Défaut | Contraintes |
| --- | --- | --- |
| `seed` | `1` | nombre fini (entier ou décimal) |
| `width`, `height` | `48` | entiers ≥ 12 |
| `maxRooms` | `8` | entier ≥ 1 |
| `roomAttempts` | `80` | entier ≥ `maxRooms` |
| `minRoomSize` | `5` | entier ≥ 3, doit tenir dans `width - 2` et `height - 2` |
| `maxRoomSize` | `9` | entier ≥ `minRoomSize` |

Résultat (`MapData`) :

- `tiles[y + 1][x + 1]` : `MapGen.Tiles.Wall` (0) ou `MapGen.Tiles.Floor` (1), coordonnées 0-based,
  anneau extérieur toujours mur ;
- `rooms` : rectangles non chevauchants (au moins une tuile d'écart) avec centre ;
- `spawns` : centre de la première salle, et centre de la dernière salle s'il y en a plusieurs ;
- `floorCount` : nombre de tuiles praticables. Les salles sont reliées séquentiellement par des
  couloirs en L : toutes les tuiles praticables sont accessibles depuis le premier spawn.

Le générateur pseudo-aléatoire interne est un LCG 32 bits (`MapGen.newRandom(seed)` expose aussi
`nextNumber`, `nextInteger`, `nextBoolean`, `shuffle`). Les tests unitaires figent des valeurs de
référence (golden) : toute modification de l'algorithme change les cartes existantes. Ne mettez à
jour ces valeurs que volontairement, et notez l'impact dans le commit.

### CLI

```bash
lune run scripts/mapgen.luau --seed 42 --width 48 --height 48 --output build/maps/arena.json --ascii
lune run scripts/mapgen.luau --help
```

`--ascii` affiche `#` (mur), `.` (sol) et les numéros des spawns. Le JSON produit peut être archivé
ou réutilisé.

### Construction en jeu (`MapBuilder`)

```lua
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local MapGen = require(ReplicatedStorage.Shared.MapGen)
local MapBuilder = require(script.Parent.World.MapBuilder)

local data = MapGen.generate({ seed = 42, width = 48, height = 48 })
local model = MapBuilder.build(data, {
	parent = workspace,
	origin = Vector3.new(0, 0, 0),
	tileSize = 8,
	floorHeight = 1,
	wallHeight = 8,
})
```

`MapBuilder.build` crée un `Model` « GeneratedMap » avec les dossiers `Floor`, `Walls`, `Spawns`
(Part et SpawnLocation ancrés), les attributs `Seed`, `Width`, `Height`, `FloorCount`, et valide
les données (dimensions, valeur de tuile inconnue). Il n'est appelé par aucun script de jeu dans
cette première version : à vous de l'invoquer depuis un système.

## 8. Dépendances (Wally)

- Ajoutez une dépendance dans `wally.toml` (`[dependencies]` ou `[dev-dependencies]`), puis
  `wally install`. `wally.lock` est versionné ; `Packages/`, `ServerPackages/` et `DevPackages/`
  sont ignorés par Git et recréés par `wally install` (en CI via `.github/actions/setup`).
- Les dossiers sont mappés en chemins **optionnels** dans les projets Rojo : l'absence de paquets ne
  casse pas le build.
- Selene exclut `Packages/**`, `ServerPackages/**`, `DevPackages/**`.
- Les liens générés par Wally sont des scripts Roblox (`script.Parent...`) : ils ne se chargent pas
  tels quels sous Lune. Un module Luau pur à tester sous Lune doit rester sans dépendance Wally, ou
  être chargé directement depuis `Packages/_Index/...` ; sinon testez-le dans une suite cloud.
- `rojo sourcemap` est relancé après `wally install` en CI pour que luau-lsp voie les paquets.

## 9. Analyse des erreurs

- **Logs** : `Logger` (niveau minimal, scope enfant, champs sérialisés avec protection des cycles).
- **Cycle de vie** : `Lifecycle` nomme le système et la phase en échec ; `init.server.luau` journalise
  l'erreur puis relance pour que le démarrage échoue visiblement.
- **Open Cloud** : le CLI préfixe chaque erreur par l'action (`Open Cloud publish place failed
  (HTTP 403): ...`) et tronque le corps à 500 caractères. La clé API n'apparaît jamais.
- **Luau Execution** : le CLI imprime tous les logs, écrit le rapport, puis échoue avec un message
  contenant l'état et le code d'erreur (`SCRIPT_ERROR`, `DEADLINE_EXCEEDED`…).
- **Avant la CI** : `lune run scripts/verify-project.luau` détecte structure incohérente, mapping
  Rojo manquant, version désynchronisée, secret en dur, garde-fou de workflow affaibli.

Guide des erreurs courantes : `docs/TROUBLESHOOTING.md`.

## 10. Règles pour un agent qui développe dans ce dépôt

1. Lire `docs/ARCHITECTURE.md`, ce guide et `docs/OPEN_CLOUD.md` avant d'intégrer une API.
2. Ne jamais utiliser une API Roblox non vérifiée dans la documentation officielle ; citer l'URL
   dans le commit ou la PR.
3. Garder `src/shared/Core` et `src/shared/MapGen` sans dépendance Roblox.
4. Ajouter ou adapter les tests unitaires pour toute logique pure ; ajouter une suite cloud pour
   tout code qui touche `Instance`, `Vector3`, `CFrame`, les services ou `game`.
5. Exécuter les vérifications (section 3) et ne jamais annoncer un test réussi sans l'avoir lancé.
6. Aucun secret dans le code, les logs, les tests ou la documentation.
7. Ne pas ajouter de publication automatique ; la production reste un acte manuel approuvé.
8. Pour toute modélisation 3D, lire d'abord `.agents/skills/sculta/SKILL.md` (section 11) ; pour un asset BLOCK EXPRESS, suivre le pipeline GeoMeshy ([PIPELINE_ASSETS.md](BLOCK_EXPRESS/PIPELINE_ASSETS.md)).
9. Pour tout asset voxel de BLOCK EXPRESS, détailler en couleurs sans ajouter de triangles
   (4 teintes par face via une tuile 2 × 2 ; 2 teintes admises pour les petits décors ≤ 80 triangles ;
   1 couleur = placeholder) et rester dans les budgets de triangles, de MeshParts et de textures de
   `docs/BLOCK_EXPRESS/ANNEXE_BUDGET_POLYGONES.md` et du § 9.6 du GDD (section 12).

## 11. Modélisation 3D avec Sculta

Sculta est un moteur de modélisation 3D headless (CLI `sculta`, serveur MCP `sculta-mcp`) qui
produit des solides étanches à partir d'un script texte `Sculta-Pipe`. Il ne parle pas à Roblox :
il écrit des fichiers locaux (GLB, STL, STEP, 3MF, OBJ, PNG, SVG).

- Guide complet, recettes vérifiées et limites : [`.agents/skills/sculta/SKILL.md`](../.agents/skills/sculta/SKILL.md)
  (copie du guide officiel `wrong-nebula/sculta`, fichier `skills/sculta/SKILL.md`).
- Installation dans le workspace cloud : binaires natifs v0.4.7 dans `~/.local/bin` (déjà dans le
  `PATH`). Dans un autre workspace, réinstaller depuis l'archive officielle
  `sculta-linux-x86_64-musl.tar.gz` du tag `v0.4.7` après vérification du fichier `.sha256`, ou
  utiliser `npx -y sculta-3d` (Node 18+).
- Commandes utiles :

  ```bash
  sculta spec | head -n 3                    # référence rapide de Sculta-Pipe
  sculta eval --strict --scene --out modele.glb --render apercu.png < script.sculta
  sculta inspect modele.glb                  # contrôle d'un GLB exporté
  ```

- Les fichiers générés ne sont pas des assets Roblox : les placer dans `src/assets/` seulement si
  le format est utilisable par Rojo, sinon les garder comme sources (par exemple sous
  `build/models/`, ignoré par Git) et ne rien publier automatiquement.

## 12. Assets voxel BLOCK EXPRESS : couleurs et budget de polygones

La conception du jeu (gameplay, biomes, architecture, budget) est dans
[`docs/BLOCK_EXPRESS/README.md`](BLOCK_EXPRESS/README.md). Pour les assets 3D, deux règles
s'ajoutent à la section 11.

- **Détail en couleurs, 0 triangle en plus.** Un voxel de 4 studs est un cube de 12 triangles (une
  face carrée = 2 triangles). Chaque face reçoit une tuile 2 × 2 de l'atlas (quatre quadrants de 4 × 4 px
  = 4 teintes) qui fait lire quatre sous-blocs de 2 studs. Un matériau = 4 teintes (clair, base, foncé,
  très foncé) dans un atlas de 64 × 64 px par biome ou 128 × 128 px commun, `ResamplerMode = Pixelated`,
  UV dans [0, 1], faces cachées supprimées du maillage. 2 teintes sont admises pour les petits décors
  ≤ 80 triangles ; 1 couleur est un placeholder de développement, à remplacer avant la phase 8. Pour
  un asset de la liste fermée héros (3 coffres, locomotive, Brio, 5 Échos légendaires ; 10 assets
  max), une variante à 16 teintes par face (tuile 4 × 4 de 16 × 16 px dans l'atlas héros dédié
  128 × 128 px, 64 tuiles) est possible sur le même maillage, sans triangle en plus. Limites : 4
  teintes par défaut, 16 au maximum, 2 pour les petits décors ≤ 80 triangles, 1 pour les
  placeholders.
- **Budget respecté.** Chaque asset reste sous son plafond de triangles et de MeshParts ; chaque île
  sous 25 000 triangles (cible) / 30 000 (max), un convoi de 7 voitures sous 9 500 / 12 000, un Écho
  sous 1 500, une scène d'exploration sous 55 000 / 120 000 (mobile). Un dépassement se corrige par
  la couleur, le partage d'atlas, la suppression de voxels décoratifs ou la simplification de la
  collision, jamais par des triangles en plus.

Références : table des budgets par asset, palettes, budgets par île, par scène et par texture dans
[`docs/BLOCK_EXPRESS/ANNEXE_BUDGET_POLYGONES.md`](BLOCK_EXPRESS/ANNEXE_BUDGET_POLYGONES.md) ;
exemple comparé (coffre : 144 triangles en 1, 2 ou 4 teintes, 288 zones perçues) dans
[`docs/BLOCK_EXPRESS/demo/README.md`](BLOCK_EXPRESS/demo/README.md).

Contrôle automatique : le manifeste suivi `assets/assets-budget.json` est mis à jour par
`scripts/build-asset.luau` à chaque rebuild réussi et vérifié par `scripts/audit-assets.luau`
(étape CI) et `tests/unit/AssetBudget.test.luau`. L'audit ouvre chaque GLB déclaré avec
`scripts/lib/Glb.luau`, mesure triangles et MeshParts, vérifie que le manifeste correspond au GLB
et applique les budgets § 4 et § 6 de l'annexe via `src/shared/Game/AssetBudget.luau` : échec au-delà
du maximum ou du nombre de MeshParts, avertissement au-delà de la cible, règle des teintes
(4 par défaut, 2 pour un petit décor ≤ 80 triangles, 1 pour un placeholder, 16 pour les assets
héros). Le premier asset (coffre) et son pipeline (source Rhai → GLB, `scripts/build-asset.luau`,
réglages d'import Studio) sont décrits dans
[`docs/BLOCK_EXPRESS/PIPELINE_ASSETS.md`](BLOCK_EXPRESS/PIPELINE_ASSETS.md).

## 13. Prototype BLOCK EXPRESS (phase 1)

Le prototype jouable gare → trajet → île → récolte → retour est décrit dans
[`BLOCK_EXPRESS/PHASE_1_PROTOTYPE.md`](BLOCK_EXPRESS/PHASE_1_PROTOTYPE.md) (boucle, commandes,
limites, procédure de test Studio). Côté code :

- `src/shared/Game/RailPath.luau` : `RailPath.new(points)` → objet `{ getLength(), sample(distance) }` ;
  `sample` retourne `{ position, tangent, yaw, distance }` (`yaw = atan2(tangent.x, tangent.z)`),
  distances bornées à `[0, longueur]`, erreurs explicites sur points invalides ou distance non finie.
  Testé par `tests/unit/RailPath.test.luau` (8 tests).
- `src/shared/Config/GameConfig.luau` : `GameConfig.Prototype` (positions, vitesse, voitures, île,
  récolte). Modifier ces valeurs suffit pour déplacer la gare, l'île ou régler la vitesse.
- `src/server/systems/ExpeditionService.luau` : construit le monde (`IslandBuilder`, `RailBuilder`,
  `TrainAssembler`, `TrainMotion`, `RemoteGuard`) et fait tourner la machine à états
  `Station → Boarding → Travel → Exploring → Returning → Station`. État public dans les attributs de
  `ReplicatedStorage.ExpeditionState` : `Phase`, `BiomeId`, `BiomeName`, `RailLength`, `Countdown`,
  `TrainDistance` (mis à jour toutes les 0,25 s).
- `src/server/systems/HarvestService.luau` : leaderstats `Éclats` / `Coffres`, nœuds à 3 coups,
  coffre 1 × par joueur et par expédition, `reset()` appelé au départ.
- `src/client/Controllers/TrainRideController.luau` et `src/client/Screens/HarvestHud.luau` :
  verrouillage local du personnage dans le train en mouvement et HUD.

Ajouter une interaction serveur : créer l'événement avec `guard:createEvent("Nom", handler)` ou
`guard:bind(event, handler)` (limite de 8 appels/s par joueur), puis valider chaque argument avec
`Validators.isNear` et la phase courante (`context.expedition:getPhase()`).
