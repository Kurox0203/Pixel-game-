# Infrastructure Roblox cloud et jeu BLOCK EXPRESS (Rojo + Lune + GitHub Actions)

Infrastructure réutilisable pour développer, tester et publier des projets Roblox depuis un
workspace cloud, sans Roblox Studio et sans machine personnelle. Budget cible : **0 €/mois**.

Le dépôt contient l'infrastructure, des briques réutilisables et le jeu **BLOCK EXPRESS** :
5 biomes jouables (Forêt de Sylve, Désert de cristal, Royaume glacé, Îles célestes, Monde
volcanique), 25 Échos, 20 ressources, 20 nœuds + 5 nœuds rares + 5 grandes veines co-op,
10 coffres, 5 secrets, 5 événements, train 7 voitures, 11 écrans, multijoueur 8 joueurs et
sauvegarde persistante. **62 tâches sur 84** sont cochées dans
[`docs/BLOCK_EXPRESS/roadmap.html`](docs/BLOCK_EXPRESS/roadmap.html) ; les 22 restantes
attendent un PC/Studio, des appareils réels ou des joueurs (voir
[`ETAT_FINAL.md`](docs/BLOCK_EXPRESS/ETAT_FINAL.md)). Les **127 modèles 3D** du jeu sont refaits
en voxel avec GeoMeshy (sources Rhai, GLB et aperçus dans
[`assets/BLOCK_EXPRESS/models/`](assets/BLOCK_EXPRESS/models/) ; galerie de revue :
[`docs/BLOCK_EXPRESS/MODELES_VOXEL.html`](docs/BLOCK_EXPRESS/MODELES_VOXEL.html)). Le jeu charge
ces modèles dès qu'ils sont importés en MeshParts dans `ReplicatedStorage.Assets.VoxelModels`
(nom du MeshPart = id du GLB) et garde les formes procédurales en secours sinon ; aucun n'est
encore importé dans Roblox Studio.

## Mise en route sur PC

1. Construire le lieu (ou télécharger l'artefact `build` du dernier run CI vert) :

```bash
rojo build default.project.json --output build/place.rbxl
```

2. Ouvrir `build/place.rbxl` dans Roblox Studio, afficher **View → Output**, puis lancer **Play
   (F5)**. Le monde (gare, 8 quais, voie, 5 îles, décors, nœuds, coffres, Échos, prompts) est
   construit au démarrage par le code : aucun import n'est nécessaire pour jouer.
3. Suivre pas à pas [`docs/BLOCK_EXPRESS/GUIDE_TEST_STUDIO.md`](docs/BLOCK_EXPRESS/GUIDE_TEST_STUDIO.md) :
   import du coffre GLB, upload des 25 WAV et des SVG (à exporter en PNG), textures, checklist
   des 3 passes de QA (boucle complète, interface/entrées/multijoueur, performance/mobile) et
   préparation de la phase 10 (test privé, fiche, badges, produits).
4. Utiliser [`docs/BLOCK_EXPRESS/GUIDE_TEST_STUDIO.md`](docs/BLOCK_EXPRESS/GUIDE_TEST_STUDIO.md) § 4
   pour noter les résultats, puis cocher la roadmap.

Aucun test Studio, visuel, mobile ou multi-client réel n'a encore été fait : le guide sert
précisément à les réaliser sur PC.

## Contenu

| Dossier | Rôle |
| --- | --- |
| `src/server`, `src/client`, `src/shared`, `src/assets` | Code Luau structuré et mappé par Rojo (`default.project.json`). |
| `assets/` | Assets BLOCK EXPRESS hors Rojo : coffre GLB + source Rhai, 127 modèles voxel GeoMeshy (`models/` : sources Rhai, GLB, aperçus, manifeste), 25 WAV + manifeste, 45 icônes SVG + logo + carte + manifeste, manifeste de budgets. |
| `src/shared/Core` | `Logger`, `Signal`, `Lifecycle` — Luau pur, testable sous Lune. |
| `src/shared/MapGen` | Génération procédurale déterministe de cartes (salles, couloirs, spawns). |
| `src/shared/Game`, `src/shared/Config` | `RailPath` (courbe échantillonnée par longueur d'arc, testée sous Lune) et `GameConfig` (constantes du prototype). |
| `src/server/World` | `MapBuilder`, `IslandBuilder` (gare, quais, 5 îles), `BiomeKit` / `ForestKit`, `EnvironmentController`, `CreatureBuilder`. |
| `src/server/Train`, `src/server/Security` | `TrainAssembler`, `TrainMotion`, `RemoteGuard`, `Validators` (train, garde de remote, contrôles serveur). |
| `src/server/systems` | `ExpeditionService`, `BoardingService`, `HarvestService` (nœuds, veines, coffres), `SecretService`, `EventService`, `CreatureService`, `CraftingService`, `QuestService`, `GardenService`, `UIService`, `TrainService`, `AudioService`, `SocialService`. |
| `src/client` | 11 écrans (`Screens/`), contrôleurs UI/audio/émotes/trajet, `TrainRideController`, HUD (`HarvestHud`). |
| `tests/` | Framework de test, tests unitaires (Lune), test headless serveur (faux moteur Lune), tests cloud (Luau Execution), test mock Open Cloud. |
| `scripts/` | CLI Open Cloud, générateur de carte, manifeste, build d'assets (GeoMeshy), vérification du projet. |
| `templates/` | Modèles : système serveur/client, composant UI, module partagé, test unitaire. |
| `.agents/skills/sculta` | Guide d'utilisation de Sculta (modélisation 3D headless) pour les agents. |
| `.github/workflows` | CI, tests cloud, release brouillon, publication production, sauvegarde. |
| `docs/` | Architecture, installation, Open Cloud, développement, tests, CI/CD, versioning, dépannage. |
| `docs/BLOCK_EXPRESS` | Conception complète du jeu BLOCK EXPRESS (GDD en 4 parties, annexe budgets, démo coffre, pipeline d'assets), galerie des modèles voxel GeoMeshy, guide de test Studio, état final et roadmap HTML. |

## Ce qui est automatisé

```text
push / PR ──▶ CI : StyLua, Selene, luau-lsp (strict), vérification projet, tests unitaires,
              tests mock, build place.rbxl + test-place.rbxl, manifeste + SHA-256
workflow_dispatch ──▶ cloud-tests : CI → vérifie la config `test` (absente : avis + arrêt, aucun appel
                      Roblox) → lieu de TEST → Luau Execution → logs + rapport
workflow_dispatch ──▶ prepare-release : CI → Release GitHub BROUILLON vX.Y.Z (aucune publication)
workflow_dispatch ──▶ publish-production : CI → approbation `production` → confirmation typée → publication
schedule (quotidien) ──▶ backup : Release préliminaire backup-AAAAMMJJ-HHMMSS (lieu + manifeste + SHA-256)
```

Aucune publication en production n'est déclenchable par `push`, `pull_request` ou `schedule`.
Les secrets ne vivent que dans les environnements GitHub ; le code ne lit que des variables
d'environnement.

L'environnement Roblox de test est **facultatif** : sans expérience de test séparée, la CI statique,
les builds Rojo, les sauvegardes et les brouillons de release fonctionnent normalement ;
`cloud-tests.yml` vérifie la CI puis s'arrête avec un avis, sans aucune requête Roblox. Le workflow
de test ne lit que des noms préfixés `ROBLOX_TEST_*` : il ne peut pas reprendre les identifiants de
production. Aucun identifiant n'est inventé quand la configuration manque.

## Démarrage rapide

Depuis un workspace cloud (ou toute machine Linux avec `curl`, `unzip`, `git`) :

```bash
# 1. Outils épinglés (Rojo 7.8.1, Lune 0.11.2, Selene 0.33.0, StyLua 2.7.0, luau-lsp 1.71.0, Wally 0.3.2)
curl -sSf https://raw.githubusercontent.com/rojo-rbx/rokit/main/scripts/install.sh | bash
export PATH="$HOME/.rokit/bin:$PATH"
rokit install --no-trust-check
wally install

# 2. Vérifications locales (les mêmes que la CI)
stylua --check .
selene .
rojo sourcemap default.project.json --output sourcemap.json
mkdir -p .cache
curl -fsSL "https://raw.githubusercontent.com/JohnnyMorganz/luau-lsp/1.71.0/scripts/globalTypes.d.luau" -o .cache/globalTypes.d.luau
luau-lsp analyze --platform=roblox --sourcemap=sourcemap.json --definitions=.cache/globalTypes.d.luau --base-luaurc=.luaurc --ignore="**/Packages/**" src
lune run scripts/verify-project.luau
lune run scripts/validate-content.luau
lune run scripts/audit-assets.luau
lune run scripts/audit-assets.luau --manifest assets/BLOCK_EXPRESS/models/models-manifest.json
lune run scripts/audit-exploits.luau
lune run tests/run-unit.luau
lune run tests/run-save.luau
lune run tests/run-mock.luau
lune run tests/run-headless.luau

# 3. Builds
mkdir -p build
rojo build default.project.json --output build/place.rbxl
rojo build test.project.json --output build/test-place.rbxl
lune run scripts/make-manifest.luau --commit "$(git rev-parse --short HEAD)" --output-dir build build/place.rbxl build/test-place.rbxl

# 4. Générateur de carte (exemple)
lune run scripts/mapgen.luau --seed 42 --width 48 --height 48 --output build/maps/arena.json --ascii
```

La configuration GitHub (dépôt public, environnements, secrets, clés API, première exécution) est
décrite pas à pas dans [`docs/SETUP.md`](docs/SETUP.md).

## Documentation

- [`docs/ARCHITECTURE.md`](docs/ARCHITECTURE.md) — plan technique, composants, flux, sécurité, limites.
- [`docs/SETUP.md`](docs/SETUP.md) — GitHub, environnements, secrets, clés API, checklist initiale.
- [`docs/OPEN_CLOUD.md`](docs/OPEN_CLOUD.md) — endpoints vérifiés, scopes, limites, commandes du CLI.
- [`docs/DEVELOPMENT.md`](docs/DEVELOPMENT.md) — structure, systèmes, UI, cartes, dépendances, erreurs.
- [`docs/TESTING.md`](docs/TESTING.md) — tests unitaires, mock, cloud, logs et rapports.
- [`docs/CI_CD.md`](docs/CI_CD.md) — workflows, déclencheurs, artefacts, garde-fous.
- [`docs/VERSIONING.md`](docs/VERSIONING.md) — branches, sauvegardes, releases, retour arrière.
- [`docs/TROUBLESHOOTING.md`](docs/TROUBLESHOOTING.md) — erreurs fréquentes et corrections.
- [`docs/BLOCK_EXPRESS/README.md`](docs/BLOCK_EXPRESS/README.md) — plan complet de BLOCK EXPRESS (GDD sections 1–12, décisions de cadrage, budgets).
- [`docs/BLOCK_EXPRESS/GUIDE_TEST_STUDIO.md`](docs/BLOCK_EXPRESS/GUIDE_TEST_STUDIO.md) — guide PC pas à pas : imports, uploads WAV/SVG, checklist des 3 passes de QA, préparation de la publication.
- [`docs/BLOCK_EXPRESS/ETAT_FINAL.md`](docs/BLOCK_EXPRESS/ETAT_FINAL.md) — état final : 62/84 tâches, livrables, vérifications, assets prêts, tâches bloquées sans PC, limites connues.
- [`docs/BLOCK_EXPRESS/roadmap.html`](docs/BLOCK_EXPRESS/roadmap.html) — étagère de développement et mini rapport.
- [`docs/BLOCK_EXPRESS/MODELES_VOXEL.html`](docs/BLOCK_EXPRESS/MODELES_VOXEL.html) — galerie statique des 127 modèles voxel GeoMeshy (aperçus, GLB, sources Rhai) ; guide et audit dans [`MODELES_VOXEL.md`](docs/BLOCK_EXPRESS/MODELES_VOXEL.md).
- [`docs/BLOCK_EXPRESS/ANNEXE_BUDGET_POLYGONES.md`](docs/BLOCK_EXPRESS/ANNEXE_BUDGET_POLYGONES.md) — budgets de triangles, de MeshParts et de textures, règle des 4 teintes par voxel.
- [`docs/BLOCK_EXPRESS/demo/README.md`](docs/BLOCK_EXPRESS/demo/README.md) — démo comparative du coffre voxel : 1 couleur, 2 teintes ou 4 teintes par face.
- [`.agents/skills/sculta/SKILL.md`](.agents/skills/sculta/SKILL.md) — guide d'utilisation de Sculta
  (modélisation 3D headless) pour les agents, copie du guide officiel `wrong-nebula/sculta`.

## Statut de vérification

Vérifié dans le workspace cloud le 24/12/2026 (dernière CI GitHub Actions verte sur la PR #31,
jobs `Quality` et `Build (Rojo)`) :

- `stylua --check .`, `selene .`, `luau-lsp analyze` (mode strict) : OK ;
- **218 tests unitaires** (42 suites, dont `HarvestRules`, `Biomes`, `AudioDefs`, `PerformanceConfig`, `ContentValidator`, viewmodels FR/EN et client Open Cloud simulé) : OK ;
- **102 tests headless** (29 suites, faux moteur Lune : boucle serveur, biomes 2–5, phase 4 veines/maillets, UI phase 8, robustesse phase 9, audit d'exploits/fuites, écrans historiques FR/EN) : OK ;
- `tests/run-save.luau` : 31 tests, OK ; `tests/run-mock.luau` : 9 tests, OK ;
- `scripts/validate-content.luau` : 5 biomes, 25 quêtes, 25 Échos, 34 recettes, 45 icônes, 25 cues audio, 0 erreur, 0 avertissement ;
- `scripts/audit-assets.luau` : coffre GLB, 25 WAV, 47 SVG, 12 PNG et streaming valides ; **127 modèles voxel GeoMeshy** audités (1 MeshPart chacun, 0 erreur, 114 avertissements de cible indicative, 0 dépassement de max strict) ;
- `scripts/audit-exploits.luau` : remotes gardés, 0 erreur ;
- `scripts/verify-project.luau` : contrôles OK sauf 2 erreurs préexistantes `.env.local` (fichiers d'environnement présents dans le workspace, absents du dépôt) ;
- builds Rojo `build/place.rbxl` (jeu complet 5 biomes) et `build/test-place.rbxl` : OK ;
- syntaxe et expressions des workflows : actionlint 1.7.12, 0 erreur ;
- branche `main` protégée (PR obligatoire, checks `Quality` et `Build (Rojo)` requis) ; les
  workflows `backup.yml`, `cloud-tests.yml` (chemin non configuré) et `prepare-deployment.yml`
  ont été vérifiés sur `main` ; la configuration Roblox attendue (noms uniquement) reste
  `ROBLOX_PRODUCTION_UNIVERSE_ID`, `ROBLOX_PRODUCTION_PLACE_ID` (environnement `production`),
  `ROBLOX_TEST_UNIVERSE_ID`, `ROBLOX_TEST_PLACE_ID` (environnement `test`) et le secret
  `ROBLOX_API_KEY` dans chaque environnement.

**BLOCK EXPRESS** : les phases 1 à 9 sont codées et couvertes par les tests automatiques ; la
phase 4 a été terminée (5 grandes veines co-op, temps de maillet T0/T1/T2 validés côté serveur,
tests). **Pas encore testé en jeu** : rendu des 5 îles, prompts et sons réels, maintien dans le
train, HUD, tactile/gamepad/clavier réels, multi-clients en latence, performances mobile et
3 passes de QA. Tout est préparé dans [`docs/BLOCK_EXPRESS/GUIDE_TEST_STUDIO.md`](docs/BLOCK_EXPRESS/GUIDE_TEST_STUDIO.md) ;
l'état exact des 62/84 tâches est dans [`docs/BLOCK_EXPRESS/ETAT_FINAL.md`](docs/BLOCK_EXPRESS/ETAT_FINAL.md).

**Non vérifié en conditions réelles** : uploads et imports Roblox (coffre GLB, 25 WAV, SVG,
textures), appels réels à Roblox Open Cloud (`inspect`, `create-experience`, `configure`,
`publish`), Luau Execution dans un lieu de test, publication réelle via `publish-production.yml`
et phase 10 (test privé 10–20 joueurs, fiche, badges, achats de test, lancement). Voir
[`docs/SETUP.md`](docs/SETUP.md) pour la configuration et [`docs/CI_CD.md`](docs/CI_CD.md) § 11
pour lancer chaque workflow depuis GitHub mobile.
