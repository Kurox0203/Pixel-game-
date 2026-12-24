# BLOCK EXPRESS — Phase 8 : interface finale

Référence : GDD partie 4 § 10–11. Cette phase livre le thème et les composants, la couche de
contrôleurs UI, sept nouveaux écrans finaux, le tableau des départs, l'écran de butin, le HUD
final, les notifications, les réglages persistants FR/EN, la boutique cosmétique, 45 icônes SVG
(+ logo et carte illustrée) et les tests headless de la matrice d'écrans. Les quatre écrans
historiques (Train, Bestiaire, Quêtes, Atelier) et les émotes sont intégrés dans la navigation
finale ; leur refonte visuelle (`LegacyChrome` : tokens Theme, `UIScale` responsive, animation
`Components.animateIn`) et leur traduction FR/EN complète (chaînes, viewmodels, émotes, bascule
live) sont livrées avec `tests/headless/LegacyUI.test.luau`. Le test de compréhension avec 3
nouveaux joueurs reste à faire.

## Règles et modèles purs (`src/shared/UI`)

- `Strings.luau` : chaînes FR/EN des nouveaux écrans, HUD, notifications, biomes, ressources,
  objets et boutique ; `t(key, vars)` avec interpolation `{name}`, `hasKey(lang, key)`,
  `keys(lang)`.
- `SettingsRules.luau` : réglages `profile.ui` (volumes 0–1 par pas de 25 %, qualité Auto/Haute/
  Performance, animations UI, particules réduites, secousse caméra, langue fr/en, quête suivie),
  validation et bornage des patchs `UiUpdate`.
- `LayoutRules.luau` : 4 profils (téléphone 390×844 ×0,9, tablette 768×1024, 1080p, 4K ×2),
  marges sûres (inset), panneaux ajustés, barre de navigation, colonnes d'inventaire, estimation
  de tenue du texte.
- `IconDefs.luau` : 45 icônes (20 ressources, 8 navigation, 5 raretés, 4 actions, 4 objets,
  4 statuts) avec glyphe procédural et tonalité, alignées sur `assets/BLOCK_EXPRESS/ui/`.
- `ShopDefs.luau` : 9 articles cosmétiques seulement (3 onglets Cosmétiques / Pass / Saison),
  prix Robux, identifiants produit, règle « aucun avantage de jeu ».
- `InventoryView.luau`, `BiomeMapView.luau`, `LootDiff.luau`, `NotificationQueue.luau` : modèles
  d'inventaire (3 onglets, tri, pagination), carte des 5 biomes (nœuds, routes, conditions,
  Échos), diff de butin avant/après expédition, file de notifications (3 visibles max, FIFO,
  bannière, durées 3,5–5 s).

## Serveur (`src/server`)

- `systems/UIService.luau` : remotes `UiSync` (S→C), `UiRequest`, `UiUpdate`, `ShopRequest`,
  `ShopEquip` (C→S) ; snapshot lecture seule (profil, soute, ressources, objets, cosmétiques,
  progression, déblocages, train, stats, réglages, quêtes, convoi, liste des membres) ;
  persistance immédiate des réglages et de la quête suivie ; prompts Roblox cosmétiques via
  `MarketplaceService` ; équipement des cosmétiques possédés.
- `Data/ProfileTemplate.luau` : bloc `ui` par défaut. `QuestService:getView` et
  `BoardingService` (`ConvoyMemberList`) alimentent le snapshot.
- `init.server.luau` enregistre `UIService` après `SocialService`.

## Client (`src/client`)

- `UI/Theme.luau` : palette crème/encre/corail/or, tailles de texte ≥ 16 px, cibles ≥ 44 px,
  durées d'animation 150–220 ms, polices.
- `UI/Components.luau` : boutons, labels, icônes, badges, barres, panneaux responsives avec
  `UIScale`, overlay, focus `GuiService.SelectedObject`, pop-in désactivable. `UI/ScreenBase.luau`
  fournit le cadre commun (titre, sous-titre, croix 44 px, corps, animation, rafraîchissement).
- Contrôleurs : `UIStateController` (snapshot + remotes + réglages optimistes), 
  `UILocalizationController` (FR/EN live), `NotificationController` (toasts, cible cliquable,
  bannière, file, expiration), `ScreenManager` (7 écrans propres + adaptateurs legacy, barre de
  navigation 6 boutons, raccourcis Tab/M/J/Échap, annulation gamepad `ButtonB`, adoption
  exclusive des raccourcis T/B/Q/U/G des écrans historiques, butin automatique au retour).
- Écrans finaux : `MainMenuScreen` (billet de train : profil, rang, XP, titre, temps de jeu,
  accès à tous les écrans, invitation), `InventoryScreen` (3 onglets, tri nom/quantité, 4
  colonnes desktop / 3 mobile, pagination, détail, « Poser » pour appâts/graines),
  `BiomeMapScreen` (5 nœuds reliés, verrouillage, ressources/Échos, conditions, choix de
  destination, accès au tableau des départs), `ShopScreen` (3 onglets, solde Prismes, achat
  Roblox, équipement), `SettingsScreen` (volumes ±25 %, qualité, accessibilité, animations,
  FR/EN, enregistrement immédiat), `DepartureBoardScreen` (destination, phase, compte à rebours,
  passagers, bonus, chef, membres, Lancer / Départ immédiat / Rejoindre / Carte),
  `LootScreen` (ressources, objets/plans, XP, expéditions/coffres/appâts, Continuer).
- `Screens/HarvestHud.luau` réécrit : quête suivie (clic vers Quêtes), biome et phase en direct,
  jauge de soute, barre rapide (atelier, appâts, scanner), bouton menu.
- `init.client.luau` monte les écrans historiques, la couche phase 8 et retourne le contexte pour
  les tests ; les `ToggleButton` historiques sont masqués.

## Assets UI (`assets/BLOCK_EXPRESS/ui`)

`scripts/generate-ui-assets.py` génère 45 icônes SVG (`icons/<id>.svg`), `logo.svg`, `map.svg`
(carte illustrée des 5 biomes) et `ui-manifest.json` (palette, catégories, fichiers). En jeu, les
icônes utilisent les glyphes procéduraux de `IconDefs` ; les SVG sont prêts à être importés dans
Roblox Studio sur PC (upload réel non fait sans PC).

## Tests

- Unitaires : `Theme`, `SettingsRules`, `LayoutRules`, `UIStrings`, `UIModels` — 200 tests
  unitaires au total (39 suites), dont vérification FR/EN des 20 ressources, 5 biomes et des
  clés des nouveaux écrans.
- Headless serveur (`tests/headless/UIService.test.luau`) : snapshot complet, validation et
  persistance `UiUpdate` (bornage, valeurs non finies refusées par RemoteGuard), quête suivie,
  `ShopRequest` (prompt Roblox, objet inconnu, déjà possédé, échec Marketplace), `ShopEquip`
  (possédé/non possédé, slots), `ConvoyMemberList` et convoi réel 2 joueurs.
- Headless client (`tests/headless/Phase8UI.test.luau`) monté via le vrai `init.client.luau` :
  bootstrap 11 écrans + barre de navigation + boutons legacy masqués, clavier (`Tab`, `M`, `J`,
  `Échap`, `T`/`B`), tactile (`Activated`), gamepad (`ButtonB`), exclusivité, inventaire (tri,
  pagination, détail, pose), carte (5 nœuds, routes, verrou, destination, déblocage), réglages
  (volumes, qualité, accessibilité, animations désactivées, FR/EN live, persistance profile.ui,
  reprise des réglages sauvegardés au join), boutique (3 onglets, achat Roblox, équipement),
  notifications (3 toasts + file, cible, bannière, fermeture, expiration), matrice responsive
  390×844 / 768×1024 / 1920×1080 / 3840×2160 (UIScale, marges sûres, colonnes, cibles ≥ 44 px),
  expédition réelle (HUD embarquement/trajet/exploration/retour, quête suivie, récolte + coffre)
  et ouverture automatique de l'écran de butin au retour.
- Total headless : 89 tests (24 suites), 0 échec.

## Limites connues

- Les 4 écrans historiques restent en français uniquement et avec leur mise en page d'origine ;
  ils sont accessibles et testés via la navigation finale, sans refonte complète ni traduction.
- Pas de PC : aucun test Roblox Studio/visuel, tactile/gamepad/appareil réel, matrice visuelle
  réelle, contraste mesuré à l'écran ou test de compréhension avec 3 nouveaux joueurs ; aucun
  upload Roblox des SVG ni des sons.
- Biomes 2–5 et phases 9–10 non traités dans ce lot.
