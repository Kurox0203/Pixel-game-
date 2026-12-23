# BLOCK EXPRESS — TrainScreen v0, CarEffects et TrainRideController 7 véhicules (phase 2)

Complète l'assemblage du train depuis le profil : interface de train v0, effets du convoi et
transport des joueurs dans les 7 véhicules (locomotive + 6 voitures). Références : GDD partie 1
§ 4.4, GDD partie 3 § 9.4 et GDD partie 4 § 10.

## TrainScreen v0

- `src/shared/Game/TrainViewModel.luau` (pur Lune + Roblox) : construit les textes du panneau à
  partir des attributs du modèle `ActiveTrain` et de la phase (`ExpeditionState.Phase`) : palier
  (T0–T5), soute, rendement, trajet, nombre de wagons, liste ordonnée `1. Maison — N1`, statut
  (`À quai — prêt au départ`, `En route — actions bloquées`, `À l'arrêt sur l'île`, etc.).
- `src/client/Screens/TrainScreen.luau` : panneau crème/encre/corail (design system GDD 4),
  bouton « Train » toujours visible (cible tactile 132 × 46 px) et raccourci clavier `T` (PC).
  Lecture seule pour l'instant : boutons d'amélioration et de personnalisation à venir avec
  l'écran complet (phases 6/8). Rafraîchi toutes les 0,2 s quand il est ouvert ou par le bouton.

## CarEffects

`src/server/Train/CarEffects.luau` décore le modèle assemblé et l'anime depuis `TrainMotion` :

- `computeState(speed, phase)` (pur) : vapeur et poussière seulement en `Travel`/`Returning` avec
  vitesse > 0, débit proportionnel à la vitesse (vapeur 2–12, poussière 1–8), sinon zéro.
- `CarEffects.new(train)` ajoute 4 roues par voiture + 4 pour la locomotive (28 roues pour
  7 véhicules), un émetteur de vapeur au-dessus de la cheminée et un émetteur de poussière à
  l'arrière du dernier wagon ; tous ancrés, sans collision.
- `update({ speed, phase, distance })` active/coupe les `ParticleEmitter` et publie sur le modèle
  `SteamRate`, `DustRate`, `WheelDistance` (les clients pourront faire tourner les roues depuis
  `WheelDistance`), `WheelCount`, `CarCount`.
- Limite v0 : pas d'assets audio (sifflet, cloche) ; à ajouter avec le lot audio.

## TrainRideController (7 véhicules)

`src/client/Controllers/TrainRideController.luau` utilise le **delta de CFrame** du train à chaque
`RenderStepped` (`trainCFrame * previous:Inverse()` appliqué au `HumanoidRootPart`) au lieu de
verrouiller une position fixe : le joueur marche librement dans et entre les voitures, jusqu'à
6 voitures + locomotive (24 slots d'embarquement).

- Détection : toute `RideZone_*` (une par voiture) ; le verrouillage est conservé même dans la
  voiture 6 à plus de 84 studs de la racine (l'ancienne limite de 45 studs relâchait le joueur).
- Volume du train en espace local : z ∈ [−96, 6], |x| ≤ 12, y ∈ [−8, 30] pour les 7 véhicules.
- Relâchement : arrivée (train arrêté ≥ 0,25 s et phase hors `Travel`/`Returning`), sortie du
  volume du train, ou changement de personnage.

Filet de sécurité serveur (`ExpeditionService`) : en `Travel`/`Returning`, un personnage sous le
niveau de la voie (plus de 4 studs sous la racine) ou à plus de 30 studs de toutes les `RideZone`
est replacé dans le prochain slot avec notification « Replacé dans le train. ».

## Déconnexion du chef

Si le joueur qui a lancé l'expédition quitte pendant `Boarding`, `Travel`, `Exploring` ou
`Returning`, le convoi continue pour les passagers (notification « Le chef de convoi est parti. Le
voyage continue pour les passagers. »), les profils restants sont conservés et le retour en gare
fonctionne ; le prochain départ choisit un nouveau chef.

## Tests

- `tests/unit/TrainViewModel.test.luau` (5 tests) : valeurs par défaut T0, formatage des paliers,
  statuts par phase, repli des attributs manquants, nettoyage des valeurs.
- `tests/headless/TrainClient.test.luau` (5 tests) : traversée des 6 voitures en marche depuis la
  voiture 6, relâchement à l'arrivée et hors volume, 8 joueurs répartis sur les 7 véhicules
  (24 slots / 6 `RideZone`), panneau TrainScreen (bouton, textes, phase, fermeture, cycle de vie,
  repli sans train).
- `tests/headless/TrainAssembly.test.luau` : 1 test CarEffects (28 roues, émetteurs, débits,
  attributs).
- `tests/headless/FullLoop.test.luau` (2 tests en plus) : 8 joueurs, chef qui se déconnecte en
  trajet, convoi qui termine ; joueur expulsé du train replacé dans un slot.
- Le faux moteur (`tests/headless/FakeRoblox.luau`) gagne `UDim2`, `Vector2`, `UDim`, les classes
  GUI/`ParticleEmitter`, `RenderStepped`, `PlayerGui`, `LocalPlayer` et
  `CFrame:PointToObjectSpace`/`ToObjectSpace` pour tester le client sans Roblox Studio.

## Limites

- Pas de test visuel ni de test multi-clients réel dans Roblox Studio (pas de PC) : la marche
  dans les 7 voitures est simulée dans le faux moteur.
- TrainScreen v0 est en lecture seule ; pas d'achat de palier, pas de personnalisation, pas de
  prévisualisation 3D.
- CarEffects v0 n'a ni son ni animation de roues côté client (attribut `WheelDistance` prêt).
