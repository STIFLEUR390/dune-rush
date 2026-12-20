# Bilan du prototype web PixiJS — archivé (tâche n°43)

Date : 20/12/2026. Le prototype web PixiJS (racine `src/`, `tests/`, `dist/`, site GitHub Pages) est **archivé comme référence** sous le tag `web-prototype`. Le produit final est le projet Godot `godot/` (bureau + mobile, hors-ligne, sans option payante). Le déploiement GitHub Pages existant peut rester en ligne à titre de démonstration du prototype ; il n'est pas le produit.

## Ce qui a été livré

- Vertical slice jouable : 1 circuit « Plage des Surfers » (3 tours, 4 IA, drift 2 paliers, turbo start, 3 items, 2 slots, rampe, boost pads, raccourci, pièces/boîtes), menus/HUD, audio synthétisé WebAudio, sauvegarde `localStorage`, tactile mobile, qualité adaptative.
- Stack : Vite + TypeScript strict + PixiJS 8.24 + `@pixi/3d` 0.2.0, Vitest.
- Qualité : 25 tests Vitest verts, `tsc --noEmit` OK, build Vite OK (~775 Ko JS / ~238 Ko gzip), parcours QA Chromium headless via `agent-browser` (voir `docs/qa.md`), déploiement GitHub Pages automatique (`.github/workflows/deploy.yml`).
- Documentation : `docs/gdd.md`, `docs/architecture.md`, `docs/adr-rendu.md`, `docs/qa.md`, `docs/recherche-et-assets.md`, `docs/backlog-v2.md`, wiki `docs/wiki/`.

## Ce qui a été repris dans Godot

- GDD, tuning et règles de course ; design de la Plage des Surfers ; flow d'écrans ; items MVP et sauvegarde comme spécifications.
- Modèles GLB Sculta (`buggy`, `palm_low`, `ramp`, `coin_low`, `item_box`, `boost_pad`, `checkpoint_arch`, `barrel`), copiés dans `godot/assets/models/`.
- Valeurs de game feel (vitesse, drift, turbo start, caméra, hors-piste) adaptées et étendues (drift 3 paliers, hors-piste/récupération tâche n°46).
- Leçons techniques : ombres désactivées, modèles allégés, option réduction des effets, contrôles tactiles, audio 100 % procédural.

## Ce qui a changé

- Produit **desktop + mobile** natif Godot 4.8 / GDScript, **sans web comme produit** ni mode en ligne.
- Contenu élargi : 5 circuits, 8 items, 4 pilotes à spéciale, coupe Grand Prix, carrière 10 épreuves, contre-la-montre + fantôme, Drift Attack, écran partagé 2 joueurs.
- Règles renforcées : aucune option payante (tâche n°47), revue IP (tâche n°42), comportement hors-piste complet (tâche n°46).
- Tests : 1201 assertions logiques + 42 assertions d'intégration de scène en Godot headless.

## Leçons

- Le prototype web a permis de figer le game feel et le contenu sans risque ; la migration Godot a pu se concentrer sur la 3D native, les entrées et les modes hors-ligne.
- Les tests de logique portables (spline, physique, items, sauvegarde) ont été rejoués tels quels côté GDScript, ce qui a limité les régressions.
- Limite : le rendu Godot n'a pas été validé visuellement dans cet environnement headless ; une passe QA sur matériel réel reste nécessaire avant publication.
