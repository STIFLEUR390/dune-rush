# Revue propriété intellectuelle — Dune Rush (tâche n°42)

Date : 20/12/2026. Périmètre : projet Godot (`godot/`) et contenu/design du dépôt.

## 1. Principe retenu

Seules les **mécaniques génériques** (idées non protégeables) sont inspirées de *Beach Buggy Racing* et *Mario Kart* : course de kart arcade, drift à paliers avec mini-turbo, turbo start, deux emplacements d'items, coupe de circuits, contre-la-montre avec fantôme local, écran partagé, comportement hors-piste. Aucun nom, personnage, circuit, item, logo, texte, son, musique, interface ou modèle 3D n'est repris d'un jeu existant.

Sources d'inspiration documentées : `docs/wiki/Beach-Buggy-Racing.md`, `BBR-Mecaniques.md`, `BBR-Powerups.md`, `BBR-Circuits-Personnages.md`, `Mario-Kart-Mecaniques.md`, `Sources.md`.

## 2. Inventaire et traçabilité des actifs

| Actif | Origine / auteur | Licence | Preuve |
|---|---|---|---|
| Code GDScript `godot/src/**` | créé pour Dune Rush (20/12/2026) | propriété du projet | historique Git |
| Scènes/UI `Main.tscn`, `GameUI.gd` | créées pour Dune Rush, `Control` programmatique | propriété du projet | code |
| Modèles 3D `buggy`, `palm_low`, `ramp`, `coin_low`, `item_box`, `boost_pad`, `checkpoint_arch`, `barrel` (copies dans `godot/assets/models/`) | générés par scripts Sculta internes | propriété du projet | `assets/models/sculta/*.sculta`, `scripts/build-assets.sh` |
| Rendu studio `assets/models/previews/*.png` | Sculta | propriété du projet | pipeline `scripts/build-assets.sh` |
| Audio (musiques, moteur, ~28 SFX) | synthèse procédurale dans `godot/src/AudioManager.gd` | propriété du projet | aucun fichier audio externe dans le dépôt |
| Logo/icône `assets/branding/logo.svg`, PNG `assets/branding/icon-*.png`, `godot/icon.svg` | SVG original généré via le MCP FreeLLMAPI (modèle texte `agnes-3.0-flash`, 20/12/2026), rasterisé avec ImageMagick 7 | propriété du projet | `assets/branding/`, `godot/icon.svg` |
| Polices | police par défaut de Godot (Open Sans, SIL OFL 1.1, embarquée dans le moteur) | OFL 1.1 | aucune police externe ajoutée |
| Images de référence `references/*.png` | générées via Replicate `flux-schnell` (voir `docs/recherche-et-assets.md`) | usage interne/référence, non embarquées dans le jeu | historique docs |
| Moteur Godot 4.8 | Godot Engine | MIT | `godot --version` |

Aucun asset importé depuis un jeu commercial, aucun texture/son/musique tiers, aucune police tierce, aucun SDK tiers.

## 3. Vérification des noms et identités

Tous les noms de contenu sont originaux :

- Jeu : **Dune Rush** ; buggy : **Riptide** ; lieu : **Plage des Surfers**, **Jungle Perdue**, **Dunes Dorées**, **Fjord de Glace**, **Base du Lagon** ; coupe : **Coupe Lagon**.
- Pilotes : **Koa**, **Mako**, **Nui**, **Tala**.
- Items : **Turbo**, **Boule de plage**, **Huile**, **Coco-roquette**, **Bouclier bulle**, **Éclair de plage**, **Mine pastèque**, **Aimant à coquillages**.
- Adversaires IA : **Maya**, **Tiki**, **Kai**, **Sunny**.

Vérification automatisée dans `godot/tests/test_runner.gd` (suite « contenu, IP et zéro option payante ») : présence des mentions interdites (noms de franchises, personnages/circuits/items des jeux cités) dans les données de contenu rejetée. Les documents de recherche/wiki citent ces franchises à titre documentaire uniquement et ne sont pas embarqués dans les builds (`exclude_filter="tests/*,docs/*,build/*"`).

## 4. Interface et textes

- Textes, libellés, messages HUD (« HORS-PISTE », « MAUVAIS SENS », « RETOUR SUR LA PISTE », « DÉBLOCAGE… »), écrans et crédits rédigés pour Dune Rush.
- Aucune police, planche d'icônes ou mise en page reprise d'un jeu existant.

## 5. Conclusion

**Conforme** : inspiration limitée aux mécaniques génériques ; tous les actifs embarqués sont originaux ou sous licence compatible (moteur MIT, police OFL embarquée). Aucun élément protégé de Beach Buggy Racing, Mario Kart ou d'un autre jeu n'est présent dans le produit final.
