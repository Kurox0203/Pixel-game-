# BLOCK EXPRESS — État final du projet (24/12/2026)

Ce document est le point de situation de référence avant les tests sur PC. Il dit ce qui est
livré et vérifié automatiquement, ce qui reste ouvert et pourquoi.

## 1. Tableau de bord roadmap

Total : **84 tâches**, dont **62 terminées** et **22 ouvertes** dans
[`roadmap.html`](roadmap.html). Les 22 tâches ouvertes demandent toutes un PC avec Roblox
Studio, un appareil réel, plusieurs joueurs ou le tableau de bord Roblox : aucune ne peut être
achevée de façon honnête dans le workspace cloud.

| Étagère / livre | Fait | Reste | Statut |
| --- | ---: | ---: | --- |
| À faire maintenant (PR #12, coffre Studio, test phase 1 Studio, design, audit) | 10 | 9 | Les 2 tâches Studio (import coffre, test phase 1) restent ouvertes ; design et audit terminés. |
| Phase 1 — Prototype jouable | 5 | 3 | Tests Studio, 2 clients en latence, chronométrage par 3 testeurs à faire sur PC. |
| Phase 2 — Premier train | 6 | 0 | Terminée. |
| Phase 3 — Forêt géante | 7 | 1 | La tâche de test mélange automatique (fait : LootRules, secret, budget) et humain/mobile (3 testeurs < 4 min, i/s mobile) : reste ouverte pour cette partie. |
| Phase 4 — Récolte et inventaire | 5 | 0 | **Terminée dans ce tour** : 5 grandes veines co-op, temps de maillet T0/T1/T2, tests ; inventaire, soute, messages, barre rapide et persistance étaient déjà livrés. |
| Phase 5 — Créatures | 5 | 0 | Terminée. |
| Phase 6 — Progression et crafting | 6 | 1 | Rythme validé par 5 testeurs à faire sur PC. |
| Phase 7 — Multijoueur | 4 | 0 | Terminée (logique et tests headless 8 joueurs). |
| Chantier Biomes 2 à 5 et 15 Échos | 6 | 0 | Terminé. |
| Phase 8 — Interface | 5 | 1 | Matrice réelle, entrées réelles, contraste et test de compréhension avec 3 nouveaux joueurs à faire sur PC. |
| Phase 9 — Optimisation et robustesse | 4 | 2 | MicroProfiler/Performance et mesures réelles + 3 passes de QA à faire sur PC. |
| Phase 10 — Publication | 0 | 5 | Non commencée : test privé, fiche/badges/icônes, produits, lancement, tests d'achat. |

## 2. Ce qui est livré et testable

- **Boucle jouable** : gare à 8 quais → embarquement 30 s ou départ immédiat → trajet → île →
  récolte/coffres/secret/événement/Échos → retour → écran de butin. 5 biomes jouables :
  Forêt de Sylve, Désert de cristal, Royaume glacé, Îles célestes, Monde volcanique.
- **Contenu** : 5 îles 160 × 160 (terrain voxel 20 × 20), 20 ressources, 20 nœuds (4 par biome),
  5 nœuds rares, **5 grandes veines co-op** (`CoopVein`, 2 joueurs à moins de 8 studs, ressource
  rare ×3), 10 coffres, 5 secrets (3 activateurs, voûte, gardien, Noyau), 5 événements ×2,
  25 Échos (5 par biome, légendaire débloqué par le secret), 25 quêtes, 34 recettes,
  45 icônes, 25 cues audio, 5 ambiances.
- **Multijoueur** : convoi 1 chef + 7 passagers, bonus +5 %/passager plafonné à +25 %, droits,
  compteurs coopératifs, émotes, coups de cœur, invitations, déconnexions, RemoteGuard.
- **Interface** : 7 écrans finaux + 4 écrans historiques intégrés (11 écrans), HUD, barre rapide,
  écran de butin, notifications, réglages FR/EN persistants, boutique cosmétique, tableau des
  départs, carte à 5 nœuds, bestiaire 25 espèces, inventaire 3 onglets.
- **Sauvegarde** : profil DataStore/ProfileStore v1, migrations, verrou de session, autosave,
  `BindToClose`, stats et déblocages persistants.
- **Récolte (phase 4 terminée)** : maillet T0 1.2 s, T1 0.9 s, T2 0.7 s avec +1 ressource tous
  les 3 coups ; temps vérifié côté serveur (rejet des coups trop rapides) et durée locale du
  prompt ajustée par le HUD ; soute 150–550, surplus perdu avec message ; inventaire et
  persistance déjà livrés en phases 6/8.

## 3. Vérifications automatiques

Dernier état connu dans le cloud (à rejouer avant chaque PR, commandes dans le
[guide Studio](GUIDE_TEST_STUDIO.md) § 0) :

| Vérification | Résultat |
| --- | --- |
| `stylua --check .`, `selene .`, `luau-lsp analyze` | 0 erreur, 0 avertissement |
| `tests/run-unit.luau` | 221 tests, 43 suites, 0 échec |
| `tests/run-headless.luau` | 105 tests, 30 suites, 0 échec (dont `Phase4.test.luau`, `VoxelModels.test.luau`) |
| `tests/run-save.luau` | 31 tests, 0 échec |
| `tests/run-mock.luau` | 9 tests, 0 échec |
| `scripts/validate-content.luau` | 0 erreur, 0 avertissement (5 biomes, 25 quêtes, 25 Échos, 25 cues) |
| `scripts/audit-assets.luau` | GLB, 25 WAV, 47 SVG, 12 PNG et streaming valides |
| `scripts/audit-exploits.luau` | remotes gardés, 0 erreur |
| `scripts/verify-project.luau` | OK sauf 2 erreurs préexistantes `.env.local` (fichiers absents du dépôt) |
| Builds Rojo | `build/place.rbxl` et `build/test-place.rbxl` OK |

## 4. Assets prêts pour le PC

| Asset | Emplacement | Nombre | État |
| --- | --- | ---: | --- |
| Coffre GLB | `assets/BLOCK_EXPRESS/chest/chest.glb` | 1 | 132 triangles, 1 MeshPart, 6 couleurs ; import Studio à faire. |
| Modèles voxel | `assets/BLOCK_EXPRESS/models/**/*.glb` | 127 | 107 148 triangles, 1 MeshPart chacun ; importés en MeshParts dans `ReplicatedStorage.Assets.VoxelModels` (nom = id GLB) pour être chargés par le jeu, repli procédural sinon ; import Studio à faire. |
| Audio WAV | `assets/BLOCK_EXPRESS/audio/*.wav` | 25 | 22 050 Hz mono 16 bits + `audio-manifest.json` ; branchés en `testAssetId` ; upload à faire. |
| Icônes SVG | `assets/BLOCK_EXPRESS/ui/icons/*.svg` | 45 | 20 ressources, 8 navigation, 5 raretés, 4 actions, 4 objets, 4 statuts ; à exporter en PNG pour Roblox. |
| Logo + carte | `assets/BLOCK_EXPRESS/ui/logo.svg`, `map.svg` | 2 | Utilisables pour la fiche et les miniatures. |
| Textures PNG | `src/assets/textures/*.png` | 12 | Atlas/normales/UI procéduraux ; pas branchés sur les surfaces en jeu. |
| Manifestes | `assets/assets-budget.json`, `ui/ui-manifest.json`, `audio/audio-manifest.json` | 3 | Validés par `audit-assets` et `validate-content`. |

Procédure détaillée, réglages d'import et suivi : [`GUIDE_TEST_STUDIO.md`](GUIDE_TEST_STUDIO.md).

## 5. Ce qui reste bloqué sans PC

1. **Studio / visuel** : aucun rendu des 5 îles, des décors, des prompts, des animations, des
   particules ou de l'interface n'a été vu ; aucun test clavier/souris/tactile/gamepad réel.
2. **Imports et uploads** : coffre GLB, 25 WAV, 45 icônes (+ logo/carte) et textures à importer
   ou téléverser dans Roblox, puis IDs à reporter.
3. **Appareils et performance** : mobile réel, MicroProfiler, onglet Performance, CPU serveur
   < 8 ms, construction d'île < 2 s, mémoire mobile < 1 200 Mo, plafonds de scènes, 3 passes QA.
4. **Humains** : 3 testeurs (boucle < 5 min, secret < 4 min), 5 testeurs (rythme), 3 nouveaux
   joueurs (compréhension), 10–20 joueurs (test privé), test à 2 clients avec 200 ms de latence.
5. **Publication** : miniatures/icônes, fiche FR/EN, badges, questionnaire d'âge, Developer
   Products et achats de test, lancement, suivi 48 h, retour arrière.
6. **Workspace uniquement** : `verify-project` signale 2 erreurs `.env.local` préexistantes
   (fichiers d'environnement locaux absents du dépôt) ; ne pas les corriger dans le dépôt.

## 6. Limites connues et choix honnêtes

- Les 127 modèles voxel GeoMeshy existent en GLB et le jeu sait les charger en MeshParts
  (`ReplicatedStorage.Assets.VoxelModels`), mais aucun n'est encore importé dans Studio : le
  rendu actuel reste les volumes procéduraux de secours (gray-box), et les textures ne sont pas
  appliquées aux surfaces.
- La recharge automatique d'un nœud 30 s après épuisement n'est pas implémentée : un nœud ou
  une veine épuisé reste désactivé jusqu'à la prochaine expédition (`HarvestService.reset`).
- Le bouton « Poser » de l'écran Inventaire prépare le choix localement et ferme l'écran
  (`ctx.placeItem`) ; poser un appât se fait via le prompt de l'Écho et planter une graine via
  l'écran Atelier/Jardin. La barre rapide du HUD ouvre l'outil, l'appât et le scanner.
- Les quêtes de ligne 6 à 25 existent dans les données et sont validées par
  `validate-content`, mais leur équilibrage complet n'a pas été joué en conditions réelles.
- Les sons utilisent les sons de test Roblox jusqu'à l'upload des 25 WAV ; les icônes utilisent
  les glyphes procéduraux jusqu'au remplacement par les PNG téléversés.
- La roadmap et le rapport dans `roadmap.html` sont la référence pour cocher les tâches faites
  sur PC.

## 7. Ordre conseillé sur PC

1. Lire [`GUIDE_TEST_STUDIO.md`](GUIDE_TEST_STUDIO.md) § 0 et ouvrir `build/place.rbxl`.
2. Importer le coffre et les 127 modèles voxel en MeshParts (`ReplicatedStorage.Assets.VoxelModels`,
   voir [`GUIDE_TEST_STUDIO.md`](GUIDE_TEST_STUDIO.md) § 1.2), uploader les 25 WAV (et les SVG
   exportés en PNG si souhaité), relancer les tests unitaires après modification de `AudioDefs`.
3. Exécuter les 3 passes de QA, remplir la fiche de résultat, corriger les bugs.
4. Mettre à jour `roadmap.html` (cases faites + mini rapport) et ouvrir une PR vers `main`.
5. Passer à la phase 10 dans l'ordre : test privé, fiche/badges/icônes, produits et achats de
   test, lancement et suivi 48 h.

[Retour au sommaire](README.md) · [Guide Studio](GUIDE_TEST_STUDIO.md)
