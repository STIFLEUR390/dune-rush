# ADR — Basculer sur Godot 4.8 pour bureau et mobile (tâche n°24)

- **Statut** : accepté le 20/12/2026 (remplace `docs/adr-rendu.md` pour le produit final).
- **Décision** : le produit final est un jeu **bureau (Windows, Linux, macOS) + mobile (Android, iOS)** développé sous **Godot 4.8 stable / GDScript typé**, stocké dans `godot/`. Le prototype web PixiJS (`src/`, `tests/`, `dist/`) est conservé comme référence et tag `web-prototype`, **pas** comme produit.

## Contexte

Le prototype PixiJS a livré un vertical slice web complet et déployé. La cible produit change : bureau et mobile natifs, hors ligne, sans monétisation. PixiJS dans un navigateur ne convient pas à des builds natifs mobiles/bureau ni aux manettes/tactile sans surcouche lourde.

## Options examinées

| Option | Avantages | Limites | Verdict |
|---|---|---|---|
| Garder PixiJS + Electron/Capacitor | réutilise le code TS | lourd, perfs 3D mobiles incertaines, « web déguisé » | rejetée |
| Godot 4.8 (GDScript) | export natif bureau + Android/iOS, scènes 3D, `Control`, entrées manette/tactile, licence MIT, import GLB | réécriture du prototype | **retenue** |
| Unity / Unreal | écosystème mûr | licences/comptes, binaires lourds, sur-dimensionné pour un kart arcade | rejetées |

## Conséquences

- Contenu du prototype **conservé** : GDD, tuning, circuit « Plage des Surfers », modèles GLB Sculta (`godot/assets/models/`).
- Réécrit en Godot : rendu, physique arcade, IA, course, UI `Control`, audio procédural, sauvegarde `user://`, entrées, builds.
- **Pas de web comme produit** : aucun preset `Web` dans `godot/export_presets.cfg` ; le workflow CI `godot.yml` vérifie l'absence de preset web.
- **Aucun mode en ligne ni réseau** : aucun nœud `HTTPRequest`/`HTTPClient`/`WebSocket`/`ENet`/`Multiplayer`, aucun compte, aucun serveur ; permission `INTERNET` désactivée sur Android (`permissions/internet=false`). Multijoueur local uniquement (écran partagé 2 joueurs).
- **Aucune option payante** : aucun SDK pub/achat/abonnement, aucune monnaie premium, aucun écran d'achat ; voir `docs/legal/zero-paid-checklist.md`.
- **Renderer** : `gl_compatibility` (desktop + mobile, pas de Vulkan obligatoire), `msaa_3d=1`, ombres désactivées, réduction des particules/secousses en option.
- **Inspirations** : mécaniques génériques de Beach Buggy Racing et Mario Kart uniquement ; noms, personnages, circuits, items et assets 100 % originaux (voir `docs/legal/ip-review.md`).

## Vérification

- `godot --version` → `4.8.stable.official.6b1d9928d`.
- `godot --headless --path godot --script res://tests/test_runner.gd` → 1201 assertions, 0 échec.
- `godot --headless --path godot --script res://tests/test_scene.gd` → 42 assertions, 0 échec.
- Exports locaux : Linux `dune-rush.x86_64` (72,6 Mo) et Windows `dune-rush.exe` (100 Mo) ; binaire Linux relancé en headless (`--quit-after 10`, code 0).
- Templates d'export 4.8 installés : Linux, Windows, macOS, Android, iOS (le web est volontairement exclu des presets).
