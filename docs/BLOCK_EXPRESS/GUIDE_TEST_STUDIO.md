# BLOCK EXPRESS — Guide de test Studio et préparation PC

Ce guide regroupe tout ce qui n'a pas pu être exécuté dans le workspace cloud : imports dans
Roblox Studio, upload des assets, trois passes de QA et préparation de la publication. Il est
écrit pour être suivi dans l'ordre sur un PC avec Roblox Studio.

État de départ vérifié automatiquement : `tests/run-unit.luau` = 218 tests / 42 suites,
`tests/run-headless.luau` = 102 tests / 29 suites, `tests/run-save.luau` = 31 tests,
`tests/run-mock.luau` = 9 tests, `validate-content`, `audit-assets` et `audit-exploits` verts,
builds Rojo OK. En revanche, **aucun rendu, son, prompt réel, appareil ou multi-client réel n'a
été vu**. Les cases de ce guide sont volontairement vides.

## 0. Préparer le PC et ouvrir le jeu

Prérequis : Roblox Studio récent, Git, et de préférence les outils épinglés du dépôt (Rojo 7.8.1,
Lune 0.11.2, StyLua 2.7.0, Selene 0.33.0, luau-lsp 1.71.0, Wally 0.3.2) :

```bash
curl -sSf https://raw.githubusercontent.com/rojo-rbx/rokit/main/scripts/install.sh | bash
export PATH="$HOME/.rokit/bin:$PATH"
rokit install --no-trust-check
wally install
mkdir -p build
rojo build default.project.json --output build/place.rbxl
rojo build test.project.json --output build/test-place.rbxl
```

Sans installer les outils : télécharger l'artefact `build` du dernier run CI vert (workflow
`ci.yml`, job `Build (Rojo)`), prendre `place.rbxl`.

1. Ouvrir `build/place.rbxl` dans Studio (**File → Open from File…**).
2. Ouvrir **View → Output** et vider la fenêtre avant chaque test : un `handler failed`, une
   erreur rouge ou un avertissement inattendu est un bug à noter.
3. Comprendre ce qui est déjà construit au démarrage : le monde est **entièrement procédural**
   (gare, 8 quais, voie, 5 îles, décors, nœuds, coffres, secrets, 25 Échos, prompts). Rien n'est
   à importer pour lancer le jeu. Le tunnel de streaming 256/1024 est dans le projet Rojo.
4. Limite connue à garder en tête : les modèles sont des volumes colorés (gray-box) ; les icônes
   de l'interface sont des glyphes dessinés par `IconDefs`, les sons utilisent encore les sons
   intégrés Roblox (`testAssetId` de `AudioDefs`). Voir la section 1 pour importer les assets
   finaux.

Commandes de vérification à refaire après toute modification (mêmes que la CI) :

```bash
export PATH="$HOME/.rokit/bin:$HOME/.local/bin:$HOME/.cargo/bin:$PATH"
stylua --check . && selene .
rojo sourcemap default.project.json --output sourcemap.json
luau-lsp analyze --platform=roblox --sourcemap=sourcemap.json \
  --definitions=.cache/globalTypes.d.luau --base-luaurc=.luaurc --ignore="**/Packages/**" src
lune run tests/run-unit.luau
lune run tests/run-save.luau
lune run tests/run-mock.luau
lune run tests/run-headless.luau
lune run scripts/validate-content.luau
lune run scripts/audit-assets.luau
lune run scripts/audit-exploits.luau
lune run scripts/verify-project.luau   # 2 erreurs .env.local préexistantes dans le cloud uniquement
```

## 1. Imports et uploads d'assets

### 1.1 Coffre GLB (tâche roadmap « Importer le coffre dans Studio »)

Fichier : `assets/BLOCK_EXPRESS/chest/chest.glb` (132 triangles, 1 MeshPart, couleurs par
sommet, 6 couleurs, 20,4 × 16,01 × 9,39 studs). Référence détaillée :
[`PIPELINE_ASSETS.md`](PIPELINE_ASSETS.md) § 4.

- [ ] Studio → **File → Import 3D…** → choisir `assets/BLOCK_EXPRESS/chest/chest.glb`.
- [ ] Laisser les réglages par défaut : **Import Only As Model** activé, **Scale Unit = Studs**,
      **Ignore Vertex Colors désactivé**, **Make Double Sided désactivé**.
- [ ] Cliquer **Import** : un seul `Model` avec un seul `MeshPart` nommé `chest`.
- [ ] Sélectionner le MeshPart et mettre **Color sur blanc (255, 255, 255)**.
- [ ] Vérifier visuellement les 6 couleurs et l'échelle (≈ 20 studs de large, soit ~5 cubes de
      4 studs) ; noter le résultat dans la checklist de [`PIPELINE_ASSETS.md`](PIPELINE_ASSETS.md).
- [ ] Noter le résultat ici : date, taille, couleurs visibles, éventuels défauts.

Note : ce coffre importé sert à valider le pipeline d'assets ; les coffres en jeu utilisent les
modèles voxel `coffre_chemin` et `coffre_cache` du § 1.2 (sinon repli procédural de
`IslandBuilder`, mêmes positions et prompts).

### 1.2 Modèles voxel (127 GLB) — chargement automatique

Les 127 modèles (`assets/BLOCK_EXPRESS/models/<famille>/<id>.glb`, liste et correspondances
dans [`MODELES_VOXEL.md`](MODELES_VOXEL.md)) ne sont pas lus directement par Roblox : il faut
les importer en MeshParts pour que le jeu les utilise. Sans import, le jeu garde ses formes
procédurales de secours : rien n'est bloquant.

- [ ] Créer dans `ReplicatedStorage` un dossier `Assets`, puis dedans un dossier `VoxelModels`.
      (Le chargeur accepte aussi `ReplicatedStorage.VoxelModels` ou `ServerStorage.VoxelModels`.)
- [ ] Pour chaque famille utile, Studio → **File → Import 3D…** → choisir les `.glb`
      (réglages par défaut : **Import Only As Model**, **Scale Unit = Studs**, **Ignore Vertex
      Colors désactivé**, **Make Double Sided désactivé**).
- [ ] Regrouper les MeshParts importés dans `ReplicatedStorage.Assets.VoxelModels` et **nommer
      chaque MeshPart exactement comme le fichier GLB** : `arbre_geant_sylve`, `moussarbre_kit`,
      `ile_foret`, `node_bois_de_sylve`, `totem_foret`, `coffre_chemin`, `quai_gare`,
      `locomotive_t0`, `wagon_maison`, `sporrin`… (un `Model` nommé comme l'id et contenant un
      `MeshPart` est aussi accepté). Les 127 ids sont dans `models-manifest.json` et dans
      `src/shared/Game/VoxelModelDefs.luau`.
- [ ] Laisser les MeshParts sur **Color blanc (255, 255, 255)** : le chargeur force déjà le blanc
      pour préserver les couleurs par sommet ; il force aussi `Anchored`, la collision et la
      position (base au sol de l'île, centrée sur l'emplacement).
- [ ] Lancer **Play** : chaque modèle importé est cloné au démarrage (le dossier de templates
      reste intact). Vérifier dans l'Explorer les attributs `Source` (`Voxel` / `Procedural` /
      `Mixed`), `VoxelModelId`, `MeshParts` et `Triangles` sur `Terrain`, `KitForet`,
      `Quay`/`Quay_2..8`, `ActiveTrain`, `Car_<n>`, `Body` des Échos, `Totem_<n>` et `Vault`.
- [ ] Noter ce qui ne s'affiche pas comme prévu (couleurs, échelle, orientation, collisions) :
      familles à retoucher, ids concernés.

Repères :

- **Remplacés quand le template existe** : terrain + dock + cascade des îles, kits de décor
  (Forêt 15, biomes 2–5 : 8 chacun), nœuds/veines/coffres, totems/voûte/gardien/cloche de vent,
  quai 1 et modules 2–8 (`quai_gare`), locomotive T0 (`locomotive_t0`), les 6 wagons, les 25
  Échos (MeshPart `Body`). Détails et choix de gameplay : `MODELES_VOXEL.md`.
- **Toujours procéduraux** : le bâtiment de gare (`gare_station`), les locomotives T1–T5, le sol
  `CarFloor_<n>` et la `RideZone_<n>` des wagons, les VFX et traînées chroma des Échos.
- **Priorité de test** : commencer par `ile_foret`, `quai_gare`, `locomotive_t0`,
  `wagon_maison`, `totem_foret`, `sporrin`, `moussarbre_kit` pour couvrir chaque builder.

### 1.3 Upload des 25 sons WAV

Fichiers : `assets/BLOCK_EXPRESS/audio/*.wav` (22 050 Hz, mono, 16 bits PCM ; générés par
`scripts/generate-audio.py`), référencés par `assets/BLOCK_EXPRESS/audio/audio-manifest.json`.
Ne pas renommer les fichiers : le champ `file` de `AudioDefs` et le manifeste sont la référence.

| Cue (`AudioDefs`) | Fichier | Catégorie | Durée | Usage |
| --- | --- | --- | ---: | --- |
| `ui_click` | `ui_click.wav` | ui | 0.08 s | Clic d'interface |
| `ui_open` | `ui_open.wav` | ui | 0.12 s | Ouverture de panneau |
| `quest_complete` | `quest_complete.wav` | ui | 0.40 s | Quête terminée |
| `quest_claim` | `quest_claim.wav` | ui | 0.35 s | Récompense réclamée |
| `harvest` | `harvest.wav` | world | 0.12 s | Coup de maillet |
| `chest` | `chest.wav` | world | 0.35 s | Ouverture de coffre |
| `totem` | `totem.wav` | world | 0.30 s | Totem activé |
| `secret_solved` | `secret_solved.wav` | world | 0.60 s | Secret résolu |
| `event_warning` | `event_warning.wav` | ambience | 0.40 s | Alerte événement |
| `event_active` | `event_active.wav` | ambience | 0.50 s | Début d'événement |
| `event_ending` | `event_ending.wav` | ambience | 0.40 s | Fin d'événement |
| `echo_discovered` | `echo_discovered.wav` | echo | 0.25 s | Espèce découverte |
| `echo_curious` | `echo_curious.wav` | echo | 0.30 s | Écho curieux |
| `echo_leave` | `echo_leave.wav` | echo | 0.25 s | Écho qui repart |
| `echo_tame` | `echo_tame.wav` | echo | 0.60 s | Apprivoisement réussi |
| `echo_cry_common` | `echo_cry_common.wav` | echo | 0.25 s | Cri commun |
| `echo_cry_rare` | `echo_cry_rare.wav` | echo | 0.35 s | Cri rare |
| `echo_cry_epic` | `echo_cry_epic.wav` | echo | 0.50 s | Cri épique |
| `echo_cry_legendary` | `echo_cry_legendary.wav` | echo | 0.80 s | Cri légendaire |
| `train_whistle` | `train_whistle.wav` | train | 0.70 s | Sifflet du convoi |
| `ambience_foret` | `ambience_foret.wav` | ambience | 2.00 s | Ambiance Forêt |
| `ambience_desert` | `ambience_desert.wav` | ambience | 2.00 s | Ambiance Désert |
| `ambience_glace` | `ambience_glace.wav` | ambience | 2.00 s | Ambiance Royaume glacé |
| `ambience_celestes` | `ambience_celestes.wav` | ambience | 2.00 s | Ambiance Îles célestes |
| `ambience_volcan` | `ambience_volcan.wav` | ambience | 2.00 s | Ambiance Monde volcanique |

Procédure :

1. Dans Studio : **View → Asset Manager**, ou Creator Dashboard → **Creations → Development
   Items → Audio → Upload** (selon la version de Studio, l'import audio peut aussi être dans
   **View → Asset Manager → Import**).
2. Téléverser les 25 fichiers WAV (un par un ou par lot). Attendre le statut « modéré/approuvé »
   avant de copier les IDs.
3. Pour chaque cue, remplacer la valeur de `testAssetId` dans
   `src/shared/Game/AudioDefs.luau` par `rbxassetid://<ID>` (garder `file`, `duration`,
   `category`, `volume`, `playbackSpeed`).
4. Mettre à jour l'assertion de `tests/unit/AudioDefs.test.luau` sur le préfixe : accepter
   `rbxasset://sounds/` **ou** `rbxassetid://` (sinon le test unitaire échoue), puis relancer
   `lune run tests/run-unit.luau` et `lune run tests/run-headless.luau`.
5. Relancer `rojo build default.project.json --output build/place.rbxl`, rouvrir le lieu et
   vérifier à l'oreille : clic UI, ouverture, récolte, coffre, totem, secret, événement, Échos,
   sifflet, 5 ambiances en boucle (couper le son avant si besoin).
6. Cocher : upload 25/25, IDs reportés, tests verts, écoute Studio vérifiée.

En attendant cet upload, le jeu reste testable avec les sons intégrés : aucune étape bloquée.

### 1.4 SVG d'interface (45 icônes, logo, carte)

Source : `assets/BLOCK_EXPRESS/ui/icons/*.svg` (20 ressources, 8 navigation, 5 raretés,
4 actions, 4 objets, 4 statuts), `assets/BLOCK_EXPRESS/ui/logo.svg` et
`assets/BLOCK_EXPRESS/ui/map.svg` ; manifeste : `assets/BLOCK_EXPRESS/ui/ui-manifest.json`.

- Roblox n'importe pas les SVG comme images de jeu : exporter d'abord chaque SVG en PNG
  (256 × 256 px pour les icônes, 512 × 192 px pour le logo, 1280 × 880 px pour la carte, fond
  transparent), avec Inkscape, un navigateur ou ImageMagick.
- [ ] Uploader les 45 icônes PNG dans **Asset Manager → Images** (ou Creator Dashboard → Decals
      / Images) ; noter les IDs dans un tableau `icône → assetId`.
- [ ] Uploader le logo et la carte (utiles pour la fiche du jeu et les miniatures, et plus tard
      pour remplacer les glyphes procéduraux de `IconDefs` si souhaité).
- [ ] Pour un remplacement dans l'UI : modifier `Components.iconBadge` / `IconDefs` pour utiliser
      `ImageLabel.Image = "rbxassetid://<ID>"` au lieu du glyphe, puis relancer tests UI et
      matrice d'écrans. L'interface actuelle reste utilisable sans ces uploads (glyphes
      procéduraux) : l'upload des SVG n'est pas bloquant pour le test privé.

### 1.5 Textures PNG (optionnel pour la QA visuelle)

12 PNG dans `src/assets/textures/` (5 atlas de biome 64 × 64, `atlas_commun` et `atlas_heros`
128 × 128, 4 normal maps 64 × 64, `ui_atlas` 512 × 512 ; voir `assets/assets-budget.json`).
Elles ne sont pas branchées sur les surfaces en jeu aujourd'hui (Parts en couleur unie). Si tu
veux les appliquer : les uploader comme Images/Textures Roblox, les affecter à des `Texture` /
`SurfaceAppearance` dans Studio ou dans le code, puis vérifier `Pixelated = true` et les budgets
(`lune run scripts/audit-assets.luau`). Sinon, passer directement à la QA.

## 2. Checklist des 3 passes de QA

Créer une fiche par passe (date, commit testé, machine/appareil, testeur, durée, bugs observés
avec priorité P0/P1/P2 et copie de l'Output). Ne cocher une passe que si **toutes** ses cases
sont vérifiées.

### Passe 1 — Boucle de jeu complète (Studio, solo, PC)

Préparation : Play (F5). Pour tester les biomes 2–5, suivre le parcours normal de déblocage :
Noyau de Sylve (secret Forêt) + Billet des Dunes → débloquer le Désert dans l'écran Atelier /
Voyage ; puis Noyau d'Ambre + Billet de Givre pour le Royaume glacé ; Noyau de Givre + Billet des
Nuages pour les Îles célestes ; Noyau d'Éther + Billet de Braise pour le Monde volcanique. En QA
rapide, un profil de test déjà avancé peut être réutilisé.

- [ ] Gare : apparition sur la plateforme, HUD (phase, quête suivie, jauge de soute, barre rapide,
      bouton menu), tableau des départs, 8 quais et prompts visibles.
- [ ] Embarquement : compte à rebours 30 s, téléportation dans le train, personnage maintenu
      dans la voiture pendant tout le trajet (ni chute ni décrochage).
- [ ] Arrivée Forêt : sortie par les portes, dock, île 160 × 160. Les 4 nœuds (`Bois de Sylve`,
      `Sporange`, `Fibre de Mousse`, `Sève Cristalline`), les 2 coffres, les 3 totems, la voûte et
      le gardien sont visibles et bien placés.
- [ ] Récolte : 1.2 s de maintien au Maillet T0 ; acheter/crafter le Maillet Serti T1 (0.9 s) puis
      le Maillet Prismatique T2 (0.7 s, +1 ressource sur 3 coups). Un clic trop rapide est refusé
      avec le message « Trop rapide ! ». Le nœud s'assombrit puis se désactive après 3 coups.
- [ ] Grande veine (`CoopVein`, cube de 6 studs au centre) : seule, elle refuse (« Il faut 2
      joueurs… ») ; à deux dans 8 studs, chaque coup donne ×3 de la ressource rare, 3 coups par
      expédition. À vérifier aussi dans les 4 autres biomes.
- [ ] Coffres : coffre du chemin et coffre caché ouvrables une fois par joueur et par expédition,
      butin et messages affichés, soute plafonnée avec message « Soute pleine, X perdu ».
- [ ] Secret Forêt : 3 totems avec 1 Sève Cristalline chacun → voûte ouverte, Moussarbre réveillé,
      Noyau de Sylve obtenu, Écho légendaire débloqué.
- [ ] Événement Forêt (`Pluie de spores`) : alerte ~5 s, phase active ~60 s (Sporange ×2), fin 3 s,
      récompense +1 Sève à partir de 5 récoltes coopératives.
- [ ] Retour : tableau de retour → trajet inverse → gare → écran de butin automatique. Relancer
      une expédition : nœuds, veines, coffres et compteurs sont réinitialisés.
- [ ] Désert : île, kit de décor, 4 ressources, 2 coffres, 3 cristaux résonants, voûte, gardien
      Solarion, Noyau d'Ambre, événement Tempête de sable, 5 Échos, retour Forêt.
- [ ] Royaume glacé : île, kit, 4 ressources, 2 coffres, 3 socles de givre, voûte, gardien
      Stellacorne, Noyau de Givre, événement Aurore boréale, 5 Échos.
- [ ] Îles célestes : île, kit, 4 ressources, 2 coffres, 3 girouettes, 3 cloches de vent qui
      révèlent les 3 ponts de nuages, voûte, gardien Éthérion, Noyau d'Éther, événement Île au
      trésor éphémère, 5 Échos.
- [ ] Monde volcanique : île, kit, 4 ressources, 2 coffres, 3 vannes de lave, voûte, gardien
      Volkanos, Noyau de Magma, événement Éruption imminente, 5 Échos.
- [ ] Inventaire : onglets Ressources / Objets / Plans, tri par nom/quantité, pagination, détail,
      jauge de soute, bouton « Poser » sur appâts/graines ; barre rapide du HUD (outil, appât,
      scanner) ouvre les bons écrans.
- [ ] Quêtes : ligne Forêt 1–5, récompenses, bouton Réclamer, quotidiennes ; Bestiaire 25 espèces
      sur 5 pages avec compteurs par biome ; Atelier (craft, améliorations, voyage) ; Jardin ;
      Boutique.
- [ ] Échos : apparition, appât, apprivoisement, bestiaire, variante chromatique, wagon
      Exposition ; objectif : 0 Écho bloqué, 0 erreur dans l'Output.
- [ ] Noter les bugs : écran, action, attendu, obtenu, priorité, capture/Output.

### Passe 2 — Interface, entrées et multijoueur (Studio)

- [ ] Matrice d'écrans : téléphone 390 × 844, tablette 768 × 1024, 1080p, 4K. Pour chaque
      format : aucun texte coupé ni superposé, boutons ≥ 44 px, marges sûres respectées, grille
      d'inventaire à 3 colonnes sur téléphone et 4 ailleurs, HUD lisible.
- [ ] FR/EN : basculer la langue dans Réglages, vérifier les 11 écrans + HUD + notifications +
      noms des 5 biomes, 20 ressources, 25 Échos et recettes ; aucune clé brute (`biome.Desert`,
      `item.*`), chaîne FR/EN identique par erreur ou texte tronqué.
- [ ] Clavier seul : Tab (inventaire), M (carte), J (quêtes), Échap (menu/fermer), T (train),
      B (bestiaire), Q (atelier), G (émotes) ; focus visible et navigation complète.
- [ ] Tactile seul (émulation ou appareil) : tous les écrans s'ouvrent, se ferment et se
      parcourent au doigt ; boutons d'action et de fermeture accessibles.
- [ ] Gamepad seul : navigation complète, bouton B pour annuler/fermer, roue d'émotes.
- [ ] Contraste et lisibilité : texte crème/encre, boutons corail/or, états sélectionnés,
      désactivés et focus ; animations désactivées dans Réglages → écran utilisable.
- [ ] Raccourcis exclusifs : ouvrir un écran final ferme l'écran historique ; aucun double écran.
- [ ] Test à 2 clients (Test → Local Server, 2 joueurs) : slots différents dans le train,
      personnages maintenus pendant le trajet, mouvement libre à l'arrivée, prompts partagés,
      coffre individuel, grande veine à 2 joueurs.
- [ ] Test à 8 clients : embarquement 30 s, départ, bonus de convoi +5 % par passager plafonné à
      +25 %, droits chef/passagers (le passager ne modifie pas le train), compteurs coopératifs,
      émotes, coups de cœur (1/jour/train), invitations.
- [ ] Déconnexions : chef qui quitte en embarquement (annulation immédiate), en trajet (retour
      d'urgence 8 s), en exploration/retour (le convoi continue) ; passager qui quitte à chaque
      phase ; arrivée en cours d'expédition ; aucun joueur bloqué.
- [ ] Test 2 clients avec ~200 ms de latence simulée (émulation réseau ou outil externe) :
      pas de désynchronisation bloquante, ordre des requêtes respecté, pas de double départ.
- [ ] Test de compréhension avec 3 nouveaux joueurs (sans guide) : boucle complète < 5 min,
      secret Forêt résolu < 4 min, compréhension de la carte, de l'inventaire et de la barre
      rapide ; noter les blocages et incompréhensions.

### Passe 3 — Robustesse, performance et mobile

- [ ] MicroProfiler lancé en exploration Forêt et dans un biome 2–5 : pas de pic anormal
      (physique, rendu, scripts) ; noter les 3 principaux postes de coût.
- [ ] Onglet Performance / Performance Stats : CPU serveur moyen < 8 ms ; construction d'île
      < 2 s (chronométrer arrivée → île prête) ; mémoire mobile < 1 200 Mo (ou estimation
      Studio en émulation téléphone).
- [ ] Scènes sous les plafonds mobiles : gare ≤ 100 000 triangles, exploration ≤ 120 000,
      voyage ≤ 90 000 (compter ou utiliser les attributs / rapports de scène).
- [ ] Endurance 8 joueurs × 1 h : pas de fuite mémoire, pas de déconnexion aléatoire, sauvegardes
      périodiques, compteur de connexions stable.
- [ ] Coupure réseau côté client puis reconnexion : profil rechargé, aucun blocage, pas de double
      session.
- [ ] Panne DataStore simulée (désactiver l'accès API Studio ou couper le réseau serveur) :
      sauvegarde en échec gérée, reprise OK, `BindToClose` sauvegarde à l'arrêt.
- [ ] Tests d'abus : injecter des payloads invalides sur les remotes (nil, NaN, `math.huge`,
      chaîne longue, table profonde) ; aucun dégât, aucune erreur de handler, joueurs toujours
      fonctionnels.
- [ ] Mobile réel si possible (téléphone/tablette) : tactile, performances, mémoire, prompts
      maintenus, lisibilité ; sinon noter « non testé mobile réel ».
- [ ] Console/émulation manette : navigation complète, prompts, achats éventuels.
- [ ] Rejouer les 3 passes après correction des P0/P1 ; une passe n'est « verte » qu'avec
      l'Output vierge d'erreur et la fiche de résultats remplie.

## 3. Préparation de la publication (phase 10)

À faire une fois les 3 passes vertes et la phase 9 validée. Ces tâches restent non cochées dans
la roadmap tant qu'elles ne sont pas faites sur Roblox.

- [ ] **Test privé 10–20 joueurs** : publier une version de test (lieu séparé ou expérience
      privée), inviter 10–20 testeurs, recueillir : compréhension des 5 premières minutes,
      équilibrage (rythme T0→T5, coûts, récompenses), bugs, confort mobile/console.
- [ ] **Icônes et miniatures** : produire 3 variantes d'icône (512 × 512) et 3 variantes de
      miniature (1920 × 1080) à partir de `assets/BLOCK_EXPRESS/ui/logo.svg`, `map.svg` et de
      captures Studio ; les comparer auprès des testeurs et garder la meilleure.
- [ ] **Fiche FR/EN** : titre « BLOCK EXPRESS », description courte et longue (train voxel,
      5 mondes, 25 Échos, collection, co-op, aucun avantage payant), genres, tags, contrôles
      PC/mobile/console.
- [ ] **Badges** : Première expédition, Secret de la Sylve, 5/5 Forêt, 25/25 Échos, T5, Premier
      coup de cœur reçu (créer dans le Creator Dashboard et vérifier leur déclenchement).
- [ ] **Questionnaire d'âge / conformité Roblox** : remplir le questionnaire de maturité, vérifier
      qu'aucune caisse aléatoire payante ni avantage payant n'existe (boutique 100 % cosmétique).
- [ ] **Passes et produits** : créer les Developer Products correspondant aux 8 entrées payantes
      de `src/shared/UI/ShopDefs.luau` (`productId` 3300001 à 3300008 sont des placeholders à
      remplacer par les vrais IDs ; `cap_gare` est gratuit), puis faire les achats de test et
      vérifier reçus, récompenses, équipement et absence d’avantage de jeu.
- [ ] **Sécurité de publication** : créer une release de sauvegarde (`backup.yml`), publier via
      `publish-production.yml` (approbation `production` + confirmation typée
      `PUBLISH-PRODUCTION`) ou Studio, puis vérifier la sauvegarde après redéploiement.
- [ ] **Lancement et suivi 48 h** : surveiller erreurs, plantages, durée de session, tunnel des
      5 premières minutes, échecs de sauvegarde ; préparer et tester la procédure de retour
      arrière (release précédente / branche `deploy/production`).

## 4. Fiche de résultat à remplir

```text
Date :
Commit testé :
Version Studio / appareil :
Testeur :
Passe 1 : [ ] OK  [ ] KO    Passe 2 : [ ] OK  [ ] KO    Passe 3 : [ ] OK  [ ] KO
Mesures : CPU serveur ___ ms | île ___ s | mémoire mobile ___ Mo | triangles gare ___ / expl. ___ / voyage ___
Uploads : WAV __/25 | SVG __/47 | coffre [ ] | textures [ ] __/12
Bugs P0 :
Bugs P1 :
Bugs P2 :
Remarques :
```

[Retour au sommaire](README.md) · [État final](ETAT_FINAL.md)
