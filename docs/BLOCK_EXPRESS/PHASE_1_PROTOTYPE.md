# BLOCK EXPRESS — Prototype phase 1 (gare → trajet → île → récolte → retour)

Prototype jouable « gray-box » de la phase 1 du GDD (partie 4, §11) : cubes colorés unis, aucune
ressource artistique finie, aucun achat. Objectif : valider la boucle complète en moins de 5 minutes
et le transport des joueurs dans le train, sans faire confiance au client.

## Boucle de jeu

1. **Gare** : le joueur apparaît sur la plateforme de la gare. Le tableau des départs (corail)
   affiche « Lancer le convoi » (maintenir E).
2. **Embarquement (3 s)** : tous les joueurs sont téléportés dans les voitures, les nœuds et le
   coffre sont réinitialisés pour la nouvelle expédition.
3. **Trajet (≈ 10 s)** : le convoi roule de la gare (z = 0) à l'île (z = 596, 600 studs à 60 studs/s).
   Côté client, `TrainRideController` verrouille le personnage dans le cadre du train : personne ne
   tombe ni ne décroche.
4. **Île (Forêt de Sylve, 64 × 64 studs)** : 3 nœuds de ressources (bois, quartz, sable), 3 coups
   chacun (1 s de maintien, le cube s'assombrit puis se désactive), et 1 coffre doré ouvrable une
   fois par joueur et par expédition.
5. **Retour** : le tableau de retour (corail, sur l'île) renvoie tout le monde dans le train, qui
   rentre à la gare. La boucle peut recommencer.

Durée estimée d'un aller-retour sans récolte : 3 s + 10 s + 10 s ≈ 23 s ; avec récolte complète,
moins d'une minute, très en dessous du critère de 5 minutes.

## Commandes et HUD

- Ordinateur : `E` maintenu sur un prompt (tableaux, nœuds, coffre). Mobile : appui long sur le
  prompt (comportement Roblox standard de `ProximityPrompt`).
- HUD (`BlockExpressHud`) : bandeau haut avec la phase en cours, le compte à rebours d'embarquement,
  une aide contextuelle, les compteurs `Éclats` et `Coffres` (leaderstats) et un toast pour chaque
  notification serveur (`Remotes.Notify`).

## Fichiers

| Fichier | Rôle |
| --- | --- |
| `src/shared/Game/RailPath.luau` | Courbe Catmull-Rom échantillonnée par longueur d'arc (Luau pur, testé sous Lune). |
| `src/shared/Config/GameConfig.luau` | Constantes du prototype (rails, vitesse, voitures, île, récolte). |
| `src/server/World/IslandBuilder.luau` | Gare, spawn, dock, île 16 × 16 cubes de 4 studs, 3 nœuds, coffre, tableaux. |
| `src/server/World/RailBuilder.luau` | Segments de voie ancrés le long du `RailPath`. |
| `src/server/Train/TrainAssembler.luau` | Locomotive + 2 voitures (sols, cloisons, portes, zones `RideZone_1/2`, 8 slots). |
| `src/server/Train/TrainMotion.luau` | Déplace le train (CFrame des parts) vers une distance cible à vitesse donnée. |
| `src/server/Security/RemoteGuard.luau` | Dossier `ReplicatedStorage.Remotes`, `Notify` limité à 5/s par joueur, `createEvent`/`bind` avec limite de 8 appels/s par joueur. |
| `src/server/Security/Validators.luau` | `getRoot`, `isNear` : contrôles serveur de portée et de personnage. |
| `src/server/systems/ExpeditionService.luau` | Machine à états `Station → Boarding → Travel → Exploring → Returning → Station`, attributs `ReplicatedStorage.ExpeditionState`. |
| `src/server/systems/HarvestService.luau` | Leaderstats, nœuds (3 coups), coffre (1 × par joueur et par expédition), `reset()`. |
| `src/client/Controllers/TrainRideController.luau` | Verrouille le personnage local dans `RideZone_*` quand le train bouge ; libère à l'arrêt (0,25 s), si le personnage s'éloigne de plus de 45 studs ou change. |
| `src/client/Screens/HarvestHud.luau` | HUD : phase, compte à rebours, aide, compteurs, toasts. |

## Ce qui est décidé par le serveur

- La phase d'expédition et la position du train : le client ne les écrit jamais.
- Les téléportations d'embarquement et de retour (`character:PivotTo` côté serveur).
- Les récoltes : chaque `ProximityPrompt.Triggered` est validé côté serveur (phase `Exploring`,
  distance ≤ 12 studs du tableau ou ≤ 16 studs d'un nœud/coffre, stock de coups restant, coffre non
  déjà ouvert par ce joueur).
- `TrainRideController` n'est qu'un rendu local : un client modifié ne peut que se décoller de son
  propre train, pas gagner de ressource ni déplacer le convoi des autres.

## Limites connues (v0)

- Pas de sauvegarde : les compteurs `Éclats` et `Coffres` sont remis à zéro à chaque session.
- Un seul convoi partagé par serveur, pas de train par joueur ni de personnalisation.
- Les nœuds et le coffre se réinitialisent à chaque départ (pas de persistance d'île).
- Pas d'assets finis : cubes de couleur unie, matériau `SmoothPlastic`.
- Le verrouillage du personnage est purement client (choix assumé pour la phase 1) ; il utilise
  `Humanoid.PlatformStand` et un recalage par image sur `Train/ActiveTrain/Root`.
- Le garde-fou `RemoteGuard:createEvent/bind` est en place mais aucun `RemoteEvent` de gameplay
  n'est encore utilisé : les interactions passent par les `ProximityPrompt` du moteur.

## Vérifier automatiquement

```bash
export PATH="$HOME/.rokit/bin:$PATH"
stylua --check .
selene .
rojo sourcemap default.project.json --output sourcemap.json
luau-lsp analyze --platform=roblox --sourcemap=sourcemap.json \
  --definitions=.cache/globalTypes.d.luau --base-luaurc=.luaurc --ignore="**/Packages/**" src
lune run tests/run-unit.luau        # 70 tests, dont 8 pour RailPath
lune run tests/run-mock.luau
lune run tests/run-headless.luau    # 5 tests : boucle serveur complète, faux moteur Lune
lune run scripts/verify-project.luau
rojo build default.project.json --output build/place.rbxl
```

## Test headless (sans Roblox Studio)

`lune run tests/run-headless.luau` démarre le vrai `src/server/init.server.luau` dans un faux moteur
Lune (`tests/headless/`) et simule toute la boucle avec 2 joueurs : embarquement, compte à rebours,
trajet, arrivée, récolte des 3 nœuds et du coffre, retour, puis une deuxième expédition pour
vérifier la réinitialisation. Il contrôle aussi les gardes serveur (phase, distance, coups
restants, coffre déjà ouvert, budget partagé) et l'ordre des phases. Résultat : 5 tests, 0 échec.

Ce test couvre la **logique serveur** uniquement : le faux moteur n'a ni physique Humanoid, ni rendu,
ni réplication. Le maintien du personnage dans le train (`TrainRideController`), le HUD et le
comportement réel des prompts restent à vérifier dans Roblox Studio ci-dessous.

## Tester dans Roblox Studio (à faire par l'utilisateur)

1. Ouvrir `build/place.rbxl` dans Roblox Studio (ou télécharger l'artefact `build` du dernier run CI
   et prendre `place.rbxl`).
2. Cliquer sur **Play** (F5). Vérifier :
   - le personnage apparaît sur la plateforme de la gare, le HUD « Gare de départ » s'affiche ;
   - approcher le tableau corail et maintenir `E` : téléportation dans la voiture, compte à rebours
     3, 2, 1, puis départ ; le personnage reste dans la voiture pendant tout le trajet ;
   - arrivée : le train s'arrête, le personnage peut sortir par les portes latérales et marcher
     sur le dock puis sur l'île ;
   - maintenir `E` sur les 3 nœuds (3 fois chacun, le cube s'assombrit) et sur le coffre (une seule
     fois) : `Éclats` et `Coffres` augmentent dans le HUD ;
   - tableau de retour : téléportation dans le train, trajet inverse, retour à la gare ; relancer
     une deuxième expédition pour vérifier la réinitialisation des nœuds, du coffre et des compteurs
     de coups.
3. Test « 2 clients dans le train » : dans Studio, onglet **Test**, choisir 2 joueurs (ou
   `Local Server` avec 2 joueurs). Vérifier que les deux personnages sont téléportés dans des slots
   différents, restent dans le train pendant le trajet et peuvent à nouveau bouger à l'arrivée.

Ce test n'a pas pu être exécuté dans le workspace cloud (pas de Roblox Studio, pas de clé Open
Cloud) : il reste à faire. Merci de signaler tout problème observé (chute, décrochage, blocage de
mouvement à l'arrivée, erreur dans la fenêtre Output).
