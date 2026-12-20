# Dune Rush

<img src="assets/branding/icon-256.png" alt="Icône Dune Rush" width="128" align="right">

Jeu de course kart arcade original (style *Beach Buggy Racing*, inspirations
Mario Kart) : drift avec mini-turbo, tremplin, pièces « coquillage d'or » et
power-ups.

## Produit final — Godot 4.8 (bureau + mobile)

- **Cible** : bureau (Windows/Linux/macOS) + mobile (Android/iOS) sous **Godot
  4.8 / GDScript typé** dans [`godot/`](godot/), **sans version web comme
  produit**, **sans mode en ligne ni en réseau** (solo + écran partagé local) et
  **sans aucune option payante** (pas d'IAP, pub, abonnement, monnaie premium
  ni DLC payant ; tout se débloque en jouant).
- **Implémenté** : 5 circuits, 8 items, 4 pilotes à spéciale, Course rapide,
  Coupe Lagon, Contre-la-montre + fantôme local, Drift Attack, écran partagé
  2 joueurs, Carrière 10 épreuves / 30 étoiles, comportement hors-piste complet
  (tâche n°46), UI Control desktop/tactile + safe areas, audio procédural.
- **Vérifié** : `godot --headless --path godot --script res://tests/test_runner.gd`
  → **1201 assertions, 0 échec** ; `res://tests/test_scene.gd` → **42
  assertions, 0 échec** ; exports Linux et Windows OK (voir
  [`docs/qa-godot.md`](docs/qa-godot.md), [`docs/builds-godot.md`](docs/builds-godot.md)).
- **Docs** : [`docs/adr-godot.md`](docs/adr-godot.md),
  [`docs/architecture-godot.md`](docs/architecture-godot.md),
  [`docs/legal/ip-review.md`](docs/legal/ip-review.md),
  [`docs/legal/zero-paid-checklist.md`](docs/legal/zero-paid-checklist.md),
  [`docs/backlog-v3.md`](docs/backlog-v3.md),
  [`docs/release-godot.md`](docs/release-godot.md),
  [`godot/README.md`](godot/README.md).
- **Wiki de design** : [`docs/wiki/Home.md`](docs/wiki/Home.md) — également
  publié sur le **wiki GitHub** : https://github.com/STIFLEUR390/dune-rush/wiki
- **Backlog** : tâches Kaneo **n°24 à n°47** ; roadmap
  [`docs/wiki/Feuille-de-route-Desktop-Mobile.md`](docs/wiki/Feuille-de-route-Desktop-Mobile.md).
- **Contribuer** : guide complet d'installation (Godot 4.8, templates d'export,
  outils optionnels), de lancement local, de tests et de contribution dans
  [`CONTRIBUTING.md`](CONTRIBUTING.md).

---

# Prototype web PixiJS (référence)

Prérequis : Node.js 20+ (testé Node 26), npm. Sculta n'est utile que pour
régénérer les modèles 3D.

```bash
npm install
npm run dev          # http://localhost:5173
npm test             # 25 tests Vitest
npm run build        # tsc --noEmit + vite build -> dist/
npm run preview      # http://localhost:4173 (build de production)
npm run assets       # régénère les GLB + aperçus depuis assets/models/sculta
```

## Contrôles

| Action | Clavier | Gamepad (standard) | Tactile |
|---|---|---|---|
| Accélérer | ↑ / W / Z | RT (ou A) | bouton GAZ |
| Freiner / reculer | ↓ / S | LT (ou B) | bouton FREIN |
| Tourner | ← → / Q D / A D | stick gauche | volant virtuel (glisser) |
| Drift (power slide) | Espace / Maj | LB / RB | bouton DRIFT |
| Utiliser l'item (avant) | E / X | X | bouton ITEM → |
| Utiliser l'item (arrière) | C (ou E + ↓) | — | bouton ITEM ← |
| Pause | Échap | Start | — |

- **Turbo start** : appuyez sur Accélérer dans le dernier quart de seconde
  avant le GO. Trop tôt = calage 0,5 s.
- **Drift** : maintenez DRIFT en tournant (vitesse > 9 m/s). La charge monte en
  2 paliers (0,6 s / 1,4 s) ; relâchez pour un mini-turbo 0,5 s / 1,0 s. Sur le
  sable, la charge plafonne au palier 1.
- **Items (2 slots)** : Turbo (boost + immunité à l'huile), Boule de plage
  (projectile qui rebondit sur les bords), Huile (piège posé derrière, ou
  devant en utilisation arrière).
- **Options** : volumes musique/SFX, mute, auto-accélération, réduction des
  secousses/particules, réinitialisation de la sauvegarde.

## Contenu du vertical slice

- 1 circuit « Plage des Surfers » (3 tours, ~655 m, 5 karts, checkpoints,
  rampe, 3 boost pads, 6 boîtes, ~46 pièces, raccourci sableux à barils).
- 4 IA (3 difficultés, trajectoire + drift + items + rubber-banding borné).
- 1 buggy « Riptide » (livrée Lagon, livrée Corail débloquée à 30 pièces),
  3 power-ups, HUD complet (position, tour, chronos, items, pièces, jauge
  drift/boost, mini-carte), menus titre/sélection/pause/résultats/options/crédits.
- Sauvegarde locale (`dunerush.save.v1`) : pièces, records, livrée, réglages.
- Responsive desktop/mobile, contrôles tactiles, mode « réduire les effets »,
  qualité adaptative, rendu WebGL2 (et WebGPU si disponible).

## Stack et architecture

- **Vite + TypeScript strict + PixiJS 8.24 + `@pixi/3d` 0.2.0**.
- 3D : `View3D`, `Model3D` (GLB Sculta), `Geometry3D` maison pour la piste,
  caméra poursuite, particules 2D projetées. Ombres désactivées pour la perf.
- Physique arcade custom déterministe (pas de WASM) dans `src/game/physics.ts`.
- HUD/menus en DOM/CSS accessibles au-dessus du canvas (voir ADR).
- Audio 100 % synthétisé (WebAudio), aucun asset externe.
- Détails : [`docs/architecture.md`](docs/architecture.md),
  [`docs/adr-rendu.md`](docs/adr-rendu.md), [`docs/gdd.md`](docs/gdd.md),
  [`docs/qa.md`](docs/qa.md).

## Structure

```
src/core/       types, tuning, save, input, audio
src/game/       track, physics, ai, race
src/render/     scene (PixiJS + @pixi/3d)
src/ui.ts       écrans, HUD, tactile, mini-carte
src/main.ts     boot, machine d'états, boucle, glue
tests/          25 tests Vitest (save, track, physics, items, race)
assets/models/  sources .sculta + GLB + aperçus PNG
references/     images de référence (key art, concept buggy, maquette, icônes)
scripts/        build-assets.sh (pipeline Sculta)
docs/           GDD, recherche, ADR, architecture, QA, backlog V2
```

## Pipeline d'assets

Les modèles sont écrits en `Sculta-Pipe` (Z-up, mètres) et exportés en GLB
multi-nœuds avec rendu studio PNG :

```bash
sculta eval --strict --scene \
  --out assets/models/glb/buggy.glb \
  --render assets/models/previews/buggy.png --view iso --size 640 \
  assets/models/sculta/buggy.sculta
```

Modèles utilisés par le jeu : `buggy`, `palm_low`, `ramp`, `coin_low`,
`item_box`, `boost_pad`, `checkpoint_arch`, `barrel` (+ `palm_tree` et `coin`
détaillés conservés comme références). `npm run assets` rejoue tout.

## Qualité

- `npm run typecheck` : OK.
- `npm test` : 25 tests (5 fichiers) verts.
- `npm run build` : OK (~775 Ko JS, ~238 Ko gzip).
- Parcours vérifié dans Chromium headless via `agent-browser` : voir
  [`docs/qa.md`](docs/qa.md).
- Déploiement automatique GitHub Pages par
  `.github/workflows/deploy.yml` à chaque push sur `main`.

## Crédits

Dune Rush est un projet original : aucun asset ni code de Beach Buggy Racing
n'est utilisé. Modèles 3D générés avec Sculta ; images de référence générées
via `treg` (Replicate `flux-schnell`) ; rendu PixiJS / PixiJS 3D ; audio
synthétisé en WebAudio. Backlog et suivi dans Kaneo (projet « Dune Rush »).
