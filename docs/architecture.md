# Architecture — Dune Rush (vertical slice)

## Vue d'ensemble

```
index.html
src/
  main.ts            # boot, machine d'états, boucle ticker, glue UI/audio/save
  ui.ts              # overlays DOM (titre, sélection, HUD, pause, résultats, options, tactile)
  styles.css         # design responsive + HUD + overlays
  core/
    types.ts         # Kart, InputState, SaveData, Settings, RaceEvent…
    tuning.ts        # TUNING : toutes les constantes de game feel
    save.ts          # localStorage versionné, parseSave/recordRace
    input.ts         # clavier (flèches/WASD/ZQSD), gamepad, tactile
    audio.ts         # synthèse WebAudio (musique, moteur, SFX)
  game/
    track.ts         # spline fermée, projection, zones, décor, checkpoints
    physics.ts       # stepKart : conduite, drift, boost, rampe, murs, décor
    ai.ts            # computeAiInput : trajectoire, freinage virages, items
    race.ts          # création course, tours/classement, pickups, items, résultats
  render/
    scene.ts         # PixiJS + @pixi/3d : monde, GLB, caméra, particules, qualité
tests/               # Vitest : save, track, physics, race, items (25 tests)
assets/models/       # scripts Sculta + GLB + aperçus PNG
docs/                # GDD, recherche, ADR rendu, architecture, QA, backlog V2
```

## Machine d'états (`Phase`)

`title → select → countdown (3 s) → racing → results → (Rejouer | Menu)`
plus `paused` (depuis `countdown`/`racing`, Échap ou bouton pause gamepad).
`InputManager.enabled` n'est vrai qu'en `countdown`/`racing`.
La carte `title`/`select` affiche le buggy d'aperçu et une caméra orbitale.

## Boucle

`app.ticker` (PixiJS) :
1. `dt = min(0.1, deltaMS/1000)`.
2. En `countdown`/`racing` : `input.getState()` → `updateRace(race, input, dt)`
   → `drainEvents()` → `handleEvents()` (audio/bannières) →
   `scene.applyEvents()` (particules/shake).
3. `ui.updateHud(race, phase)` (texte, slots, jauge, mini-carte, bannière live).
4. `scene.update(dt, race, settings, phase)` (karts, items, particules, caméra).
5. Son moteur selon la vitesse ; échantillonnage perf pour la qualité adaptative.

## Coordonnées et piste

- Monde : Y haut, X/Z sol. Karts : `x, y, z, heading` ; avance
  `(sin h, cos h)` ; droite `(cos h, -sin h)`.
- `Track` : 14 points de contrôle Catmull-Rom fermés → ~X m ; ré-échantillonnage
  à pas constant (~1,5 m). `sample(s)` interpole position/tangente/cap ;
  `worldAt(s, lateral)` ; `project(x, z)` cherche le point le plus proche puis
  projette sur la tangente (`s`, `lateral`).
- Zones : route `|lateral| ≤ 5,5 m` ; corridor `+9 m` (murs invisibles), `+21 m`
  dans la zone de raccourci `0,54–0,66 L` ; checkpoints `0, 25, 50, 75 % L` ;
  rampe `0,44 L` ; 3 boost pads ; 6 boîtes ; ~46 pièces.
- Décor : palmiers (modèle allégé), barils, 4 arches, rampe, pads. Les
  obstacles (palmiers/barils) sont des cercles pour la collision.

## Conduite (`stepKart`)

- Accélération : vitesse cible `26 m/s` route, `19` hors-piste, `34` en boost
  (`× speedMul` IA), accél 14, frein 24, drag 4,5/9.
- Direction : `heading += steer × clamp(|v|/9, 0.15..1) × 1.65 × multiplicateurs`
  (drift ×1.2 route, air ×0.35, marche arrière inversée).
- Drift : déclenché si touche drift + vitesse > 9 + `|steer| > 0.15` + au sol ;
  reste actif tant que la touche est maintenue et que la vitesse > 6,5 (le
  contre-braquage redresse sans interrompre la charge). Charge continue (bloquée
  au-delà du palier 1 hors-piste) : palier 1 à 0,6 s, palier 2 à 1,4 s.
  Relâche → boost 0,5 s / 1,0 s. Mur/impact → pas de boost.
- Rampe : dans `|Δs| < 2,4 m`, `|lateral| < 2,2 m`, vitesse > 6 → `vy = 7,2`,
  gravité 18, atterrissage sans dégâts (+ événement `land`).
- Boost pads : `boostTime = 1,2 s`, cooldown 0,6 s.
- Turbo start (dans `race.ts`) : appui accélération dans les 0,25 s avant GO →
  boost 1,0 s ; plus tôt → calage 0,5 s.
- Collisions : murs de corridor (clamp + vitesse ×0,5), obstacles (poussée +
  vitesse ×0,82), karts entre eux (séparation douce).

## Course, IA et items

- Grille : 4 IA devant, joueur dernier (`s = L − 21`).
- Tours : `updateProgress` accumule `raceDist` (Δs bouclé), marque les
  checkpoints 1–3, valide la ligne d'arrivée seulement si les 3 checkpoints sont
  visités. 3 tours → `finished`, `finishRaceNow` calcule `results`.
- Classement : finis par temps, puis non-finissimes par `raceDist`.
- IA : lookahead `7 + 0,35 v` sur la spline avec ligne propre ; vitesse cible
  réduite par la courbure ; drift dans les virages ; items (turbo en ligne
  droite, boule vers l'avant/arrière, huile si un adversaire suit) ; reset si
  coincée > 2 s ; difficulté `0,84/0,93/1,02` + rubber-band borné
  (`+6 % / −4 %`, désactivé en Difficile).
- Items : 2 slots ; tirage pondéré par position (dernier → plus de turbo/boule).
  - Turbo : boost 1,5 s + immunité huile 1,5 s.
  - Boule de plage : projectile 30 m/s, 3 rebonds sur les murs du corridor,
    touche un kart (spin 1,2 s), ne touche pas son lanceur avant 0,5 s.
  - Huile : flaque 12 s derrière (ou devant en usage arrière), spin 1,0 s,
    ignorée par l'immunité turbo.
- Fins de course : le joueur déclenche `results` ; les IA déjà finies gardent
  leur temps, les autres sont classées par distance (temps « — »).

## Rendu (`scene.ts`)

- `Application` PixiJS (WebGPU si dispo, sinon WebGL2) puis `View3D` avec
  environnement hémisphérique et `DirectionalLight`.
- Monde : océan + île de sable (plans), rubans `Geometry3D` pour route et
  bordures, ligne de départ, modèles GLB Sculta, pools (4 balles, 4 huiles).
- Karts : wrapper `Container3D` (position/cap + glissement visuel de drift) et
  `Model3D` (rotation π pour orienter l'avant GLB vers +Z, échelle 0,8). Les
  matériaux `buggy_paint_teal` / `buggy_paint_coral` sont clonés/teintés selon
  `KART_COLORS`.
- Caméra poursuite : position lissée derrière le kart, `lookAt` en avant, FOV
  60→68 en boost, shake borné (désactivé si `reduceMotion`).
- Particules 2D projetées par `worldToScreen`.
- Qualité : détection rendu logiciel, pas d'AA MSAA dans ce cas, ombres
  désactivées, bascule résolution 0.75 si moyenne > 24 ms.

## Persistance et UI

- `save.ts` : clé `dunerush.save.v1`, validation stricte, défauts, déblocage
  corail à 30 pièces, records par circuit.
- `ui.ts` : un seul template DOM, écrans togglés par `setPhase`, mini-carte
  canvas (tracé + 5 karts), contrôles tactiles (volant virtuel + boutons),
  options (volumes, mute, auto-accélération, réduction des effets, reset).
- `window.__duneRush` expose l'état (diagnostic/QA) et `debugFinish()` pour
  tester l'écran de résultats sans attendre 3 tours réels.
