# Dune Rush — dossier de lancement (assets, recherche, backlog)

Jeu de course kart arcade dans le navigateur, inspiré de Beach Buggy Racing, sans
reprendre son IP. Nom de travail : **Dune Rush**. Dépôt local :
`/home/opencode/workspace/racing`. Backlog Kaneo : projet `Dune Rush` (workspace
Aplix), 23 tâches en `To Do` (IDs et titres dans Kaneo).

## 1. Installation Sculta (fait le 2026-12-19)

- Binaires natifs 0.4.7 dans `~/.local/bin/sculta` et `~/.local/bin/sculta-mcp`
  (script d'install officiel, SHA-256 vérifié).
- MCP global OpenCode `sculta` connecté (outils `eval`, `inspect`, `tx`, `export`).
- Skill projet : `.agents/skills/sculta/SKILL.md`.
- Test de fumée strict OK (`WT=ok`, `NM=0`, GLB + PNG + SVG générés).

Régénérer tous les modèles :

```bash
cd /home/opencode/workspace/racing
for m in buggy palm_tree ramp coin item_box boost_pad checkpoint_arch barrel; do
  sculta eval --strict --scene \
    --out assets/models/glb/$m.glb \
    --render assets/models/previews/$m.png --view iso --size 640 \
    assets/models/sculta/$m.sculta
done
```

## 2. Modèles 3D générés (Sculta → GLB)

| Script (`assets/models/sculta/`) | GLB + aperçu | Notes |
|---|---|---|
| `buggy.sculta` | `buggy.glb` (133 Ko) | Buggy héros, 17 nœuds (coque, arceau, ailes, 4 pneus + 4 jantes, sièges, phares, pare-chocs, échappements). Avant +Y, Z-up, roues séparées pour la rotation. |
| `palm_tree.sculta` | `palm_tree.glb` | Palmier : tronc `loft`, 12 palmes séparées (animation vent), 3 cocos. Base z=0. |
| `ramp.sculta` | `ramp.glb` | Tremplin bois, montée vers +X, largeur Y, planches antidérapantes, rails corail. |
| `coin.sculta` | `coin.glb` | Pièce « coquillage d'or » verticale (face ±Y), étoile sur les 2 faces, à faire tourner autour de Z. |
| `item_box.sculta` | `item_box.glb` | Boîte à bonus cubique (1,1 m) à étoile, centrée, pour flotter et tourner. |
| `boost_pad.sculta` | `boost_pad.glb` | Dalle 1,9 × 2,6 m, 3 chevrons émissifs pointant +Y. |
| `checkpoint_arch.sculta` | `checkpoint_arch.glb` | Portique « START », poteaux bois, poutre corail, texte sur 2 faces, drapeaux à damier. |
| `barrel.sculta` | `barrel.glb` | Baril corail à bandes crème, obstacle décoratif. |

Tous les meshes passent `--strict` (`WT=ok`, `NM=0`). Les avertissements
d'intersection inter-pièces sont normaux pour un assemblage de jeu (pièces
distinctes dans le GLB).

## 3. Images de référence (`references/`)

- `keyart.png` (16:9) — ambiance plage tropicale, buggy corail/teal, tiki.
- `buggy-concept.png` (1:1) — concept véhicule, planche de surf sur l'arceau, roues orange.
- `gameplay-chasecam.png` (16:9) — maquette de vue poursuite, piste lagune, pads, HUD.
- `powerups-sheet.png` (1:1) — planche d'icônes de power-ups.

Note : `freellmapi` n'expose aucun outil de génération d'image (texte seulement).
Le générateur d'images intégré OpenCode a échoué (solde vide). Les 4 images
ont été générées via `treg` → Replicate `black-forest-labs/flux-schnell`
(0,003 $ l'appel, 10 images facturées 0,03 $ au total à cause de relances
répétées, 4 conservées). Solde treg restant : 0,84413 $.

## 4. Recherche — ce qui fait Beach Buggy Racing

Sources : pages Vector Unit / fiches de jeu / guides de raccourcis et avis
(consultés le 2026-12-19).

- **Course kart arcade hors-piste** : physique permissive et lisible, drift /
  power slide, sauts, raccourcis à risque (tremplins, tortues, champignons,
  ponts), plusieurs lignes par circuit.
- **Power-ups** : 40+ items (offensifs, défensifs, pièges), 2 slots, utilisables
  avant ou en arrière, améliorables ; capacité spéciale par personnage chargée
  au cours de la course.
- **Contenu** : 13 pilotes, 40+ véhicules (peintures/livrées), 19 circuits
  thématiques (jungle, pyramides, épaves pirates, labo alien, glace/lave),
  pièges et créatures (yétis, dragons).
- **Modes** : aventure/carrière (carte, étoiles, boutique, déverrouillages),
  championnats, contre-la-montre, tournois ; 4 difficultés ; multijoueur local
  1–4 écrans partagés ; défis quotidiens.
- **Contrôles** : auto-accélération optionnelle, turbo start (accélérer au bon
  moment), drift facile à déclencher.

### Décisions proposées pour notre vertical slice

1. **Rendu** : PixiJS v8 + `@pixi/3d` (WebGPU → WebGL2) avec GLB Sculta, HUD 2D
   PixiJS par-dessus. Spike préalable obligatoire (tâche 2) ; repli Three.js ou
   PixiJS 2D pseudo-3D si `@pixi/3d` 0.x bloque.
2. **Physique** : arcade custom (vitesse, courbure, dérapage) ou Rapier3D pour
   les collisions ; pas de moteur lourd type suspension réaliste.
3. **MVP** : 1 circuit « Plage des Surfers », 1 buggy (couleurs), 4 IA,
   3 power-ups (Turbo, Boule de plage, Huile), 2 slots, pièces, menus + HUD +
   résultats, sauvegarde locale, audio.
4. **Plus tard (V2)** : écran partagé, carrière complète, autres circuits,
   personnages à spéciale.

## 5. Backlog Kaneo (projet `Dune Rush`)

23 tâches `To Do` couvrant : GDD, spike rendu/physique, scaffold + pipeline
assets, boucle de jeu, chargement/fallback, physique et contrôles, drift/turbo
start, caméra, données circuit, décor/collisions, course/tours/classement,
IA, power-ups, HUD/menus, audio, sauvegarde, polish, mobile/accessibilité,
performance, tests/QA, build+doc, déploiement (après accord), backlog V2.
