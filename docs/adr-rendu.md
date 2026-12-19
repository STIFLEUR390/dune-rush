# ADR — Rendu 3D et physique (tâche Kaneo n°2)

## Contexte

Le vertical slice de Dune Rush est une course kart arcade dans le navigateur,
avec un HUD 2D, 5 karts, un circuit, du décor 3D (GLB générés par Sculta) et
des objets dynamiques. Le GDD imposait un spike avant de s'engager sur
`@pixi/3d` 0.2 (bibliothèque récente, 0.x).

## Options évaluées

1. **PixiJS v8.24 + `@pixi/3d` 0.2.0** + physique arcade custom.
2. **Three.js** + physique custom (repli prévu au GDD).
3. **PixiJS 2D** seul (pseudo-3D).

## Décision

**Option 1 retenue** : PixiJS `8.24` pour l'application (ticker, canvas,
`Assets`) et `@pixi/3d` `0.2.0` pour la scène 3D (`View3D`, `Model3D`,
`Mesh3D`, `Geometry3D` maison pour la piste, `DirectionalLight`).

- **WebGPU → WebGL2** : WebGPU est choisi seulement si `isWebGPUSupported()`
  répond vrai et si le navigateur n'est pas identifié comme rendu logiciel
  (SwiftShader/llvmpipe). Sinon WebGL2. Si `app.init` WebGPU échoue, un second
  essai en WebGL2 est fait.
- **Rendu** : les GLB Sculta sont chargés via `Assets.load<Scene3DSource>` et
  instanciés en `Model3D`. La piste est un ruban `Geometry3D` (positions,
  normales, indices) construit depuis la spline ; l'île, l'océan et la ligne de
  départ sont des primitives.
- **Physique custom déterministe** (`src/game/physics.ts`) : pas de Rapier.
  Le kart évolue sur le plan XZ, la piste est projetée par échantillonnage
  (s curviligne + latéral). Les collisions murs/décor sont des volumes simples.
  Ce choix donne un contrôle total du game feel (drift, boost, tremplin) et
  reste testable unitairement sans WASM.
- **HUD et menus en DOM/CSS** au-dessus du canvas (calque `#ui`), et non en
  sprites PixiJS 2D. Le rendu 3D reste PixiJS/`@pixi/3d`. Ce choix facilite
  l'accessibilité (boutons natifs, focus, lecteurs d'écran), le responsive et
  la testabilité `agent-browser`, sans coût de rendu GPU.
- **Ombres désactivées** et **modèles allégés** (`palm_low.glb` 3 nœuds,
  `coin_low.glb` 1 nœud) pour tenir la cible 60 fps desktop / 30 fps mobile.
  Le rendu logiciel headless est détecté pour couper l'anti-aliasing MSAA et
  fixer la résolution à 1.
- **Qualité adaptative** : si la moyenne dépasse ~24 ms/frame sur une fenêtre
  d'observation en course, la résolution passe à 0.75 (`setQuality(true)`) et
  un message discret l'indique.
- **Particules** : pool de 90 sprites PixiJS 2D projetés depuis des positions
  monde via `view.worldToScreen` (poussière, drift, boost, impacts).
- **Audio** : synthèse WebAudio pure (aucun asset externe, aucun coût de
  licence), musique et moteur procéduraux.

## Conséquences

- Positif : une seule boucle et un seul canvas ; HUD/menus accessibles ;
  itération rapide ; aucun WASM physique ; GLB Sculta utilisés directement.
- Négatif : `@pixi/3d` reste en 0.x (API susceptible de changer, épinglée via
  `^0.2.0` dans `package.json`) ; pas d'ombres portées ; HUD hors du canvas
  (pas de capture unique canvas, mais captures d'écran navigateur OK).
- Vérifié le 2026-12-19 dans Chromium headless via `agent-browser` : scène
  rendue, karts visibles et orientés correctement, HUD opérationnel, repli
  WebGL2 actif.
