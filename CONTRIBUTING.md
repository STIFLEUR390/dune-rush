# Contribuer à Dune Rush

Merci de vouloir aider ! Dune Rush est un jeu de course kart arcade original, **hors-ligne**, **sans aucune option payante**, dont le produit final est développé sous **Godot 4.8 / GDScript** dans [`godot/`](godot/). Le prototype PixiJS à la racine est conservé comme référence (`web-prototype`), pas comme produit.

## 1. Ce qu'il faut installer

### Obligatoire pour le produit Godot

| Outil | Version | Rôle |
|---|---|---|
| [Git](https://git-scm.com/) | récent | cloner et contribuer |
| [Godot Engine](https://godotengine.org/download/archive/) | **4.8-stable** exactement (`godot --version` → `4.8.stable.official.6b1d9928d`) | éditeur, import, tests, exports |

Installation de Godot 4.8 :

- **Linux** : télécharger `Godot_v4.8-stable_linux.x86_64.zip` depuis la page des releases officielles, dézipper, puis :
  ```bash
  mkdir -p ~/.local/bin
  unzip Godot_v4.8-stable_linux.x86_64.zip -d /tmp/godot
  mv /tmp/godot/Godot_v4.8-stable_linux.x86_64 ~/.local/bin/godot
  chmod +x ~/.local/bin/godot
  # s'assurer que ~/.local/bin est dans le PATH
  godot --version
  ```
- **macOS** : télécharger `Godot_v4.8-stable_macos.universal.zip`, glisser `Godot.app` dans `/Applications`, puis créer un lien pratique :
  ```bash
  sudo ln -sf /Applications/Godot.app/Contents/MacOS/Godot /usr/local/bin/godot
  godot --version
  ```
- **Windows** : télécharger `Godot_v4.8-stable_win64.exe.zip`, dézipper `Godot_v4.8-stable_win64.exe`, l'ajouter au `PATH` (ou renommer le binaire en `godot.exe`) et vérifier dans PowerShell : `godot --version`.

Sous Linux headless, un avertissement `libfontconfig.so.1` ou `Unable to load fontconfig` peut apparaître : il est sans effet sur les tests et les exports.

### Templates d'export (pour créer des builds)

Télécharger `Godot_v4.8-stable_export_templates.tpz` sur la même page de releases, l'extraire, puis copier le contenu du dossier `templates/` dans :

| Système | Dossier cible |
|---|---|
| Linux | `~/.local/share/godot/export_templates/4.8.stable/` |
| macOS | `~/Library/Application Support/Godot/export_templates/4.8.stable/` |
| Windows | `%APPDATA%\Godot\export_templates\4.8.stable\` |

Alternative : dans l'éditeur Godot, **Éditeur → Gérer les modèles d'export → Télécharger et installer**.

Exemples :

```bash
mkdir -p ~/.local/share/godot/export_templates/4.8.stable
unzip Godot_v4.8-stable_export_templates.tpz -d /tmp/godot_templates
cp -r /tmp/godot_templates/templates/* ~/.local/share/godot/export_templates/4.8.stable/
```

### Optionnel selon ce que vous modifiez

- **Node.js 20+ et npm** (testé Node 26) : uniquement pour lancer le **prototype web PixiJS** de référence à la racine (`npm install`, `npm test`).
- **Sculta 0.4.7** (CLI `sculta` dans le `PATH`, voir `.agents/skills/sculta/SKILL.md`) : uniquement pour régénérer les modèles 3D depuis `assets/models/sculta/*.sculta` (`npm run assets`). Les GLB déjà exportés sont dans `assets/models/glb/` et copiés dans `godot/assets/models/`.
- **Java 17 + Android SDK** : uniquement pour exporter un APK Android localement.
- **macOS + Xcode + compte développeur Apple** : uniquement pour exporter/signer iOS.

## 2. Cloner et lancer le jeu en local

```bash
git clone https://github.com/STIFLEUR390/dune-rush.git
cd dune-rush
```

### Produit Godot (mode normal)

```bash
# 1. Importer les ressources (GLB, scripts, classes) — à refaire après ajout de fichiers
godot --headless --path godot --import

# 2. Lancer le jeu dans une fenêtre
godot --path godot
```

Sinon, ouvrez `godot/project.godot` dans l'éditeur Godot 4.8 puis appuyez sur **F5**.

Contrôles par défaut : flèches + Espace (drift), E/C (item avant/arrière), Q (spéciale), Échap (pause). Préréglage ZQSD et manette/tactile disponibles dans le jeu et `godot/README.md`.

### Tests et vérifications locales

```bash
# Suite logique headless : 1201 assertions (contenu/IP/zéro payant, circuits, physique,
# hors-piste, sauvegarde, course/IA, items, spéciales, modes/coupe/carrière)
godot --headless --path godot --script res://tests/test_runner.gd

# Test d'intégration de la scène principale (Main + UI + WorldView + audio) : 42 assertions
godot --headless --path godot --script res://tests/test_scene.gd

# Smoke test de démarrage
godot --headless --path godot --quit-after 8
```

Les deux suites doivent finir avec `0 failed` et un code de sortie 0. Lancez-les **avant toute pull request**.

### Exports locaux

```bash
mkdir -p godot/build/linux godot/build/windows
godot --headless --path godot --export-release "Linux" godot/build/linux/dune-rush.x86_64
godot --headless --path godot --export-release "Windows Desktop" godot/build/windows/dune-rush.exe
```

Les sorties vont dans `godot/build/` (ignoré par Git). Presets disponibles : `Linux`, `Windows Desktop`, `macOS`, `Android`, `iOS`. Détails Android/iOS et CI : [`docs/builds-godot.md`](docs/builds-godot.md). **Aucun preset Web** ne doit être ajouté.

### Prototype web PixiJS (référence uniquement)

```bash
npm install
npm run dev          # http://localhost:5173
npm test             # 25 tests Vitest
npm run build        # tsc --noEmit + vite build -> dist/
npm run preview      # http://localhost:4173
```

Prérequis : Node.js 20+ (testé Node 26), npm.

### Régénérer les modèles 3D (optionnel)

```bash
npm run assets       # nécessite Sculta installé ; réexporte les GLB + aperçus
```

Conventions Sculta : Z-up, mètres, avant du buggy **+Y**, export strict multi-pièces `sculta eval --strict --scene`, vérifier `WT=ok` et `NM=0`. Les scripts sources sont dans `assets/models/sculta/`, le pipeline dans `scripts/build-assets.sh`. Après régénération, copiez les GLB utiles dans `godot/assets/models/` et relancez `godot --headless --path godot --import`.

## 3. Comprendre le projet avant de coder

- **Produit Godot** : `godot/src/Main.gd` (machine d'écrans, boucle, entrées, audio, sauvegarde), `godot/src/core/` (contenu, tuning, piste, physique, IA, course, progression, sauvegarde), `godot/src/ui/GameUI.gd`, `godot/src/render/WorldView.gd`, `godot/src/AudioManager.gd`.
- **Documentation** : [`docs/architecture-godot.md`](docs/architecture-godot.md), [`docs/qa-godot.md`](docs/qa-godot.md), [`docs/adr-godot.md`](docs/adr-godot.md), [`docs/wiki/Home.md`](docs/wiki/Home.md), [`godot/README.md`](godot/README.md).
- **Backlog** : tâches Kaneo n°24–47 (accès mainteneurs) ; le backlog V3 hors-ligne gratuit est dans [`docs/backlog-v3.md`](docs/backlog-v3.md).
- **Règles de design** : `AGENTS.md`, `docs/wiki/Feuille-de-route-Desktop-Mobile.md`, `docs/wiki/Comportement-Hors-Piste.md`, `docs/legal/ip-review.md`, `docs/legal/zero-paid-checklist.md`.

## 4. Comment contribuer

1. **Choisir un sujet** : ouvrez une issue GitHub ou reprenez une tâche du backlog (Kaneo pour les mainteneurs). Pour un changement notable, discutez-en d'abord dans une issue.
2. **Créer une branche** depuis `main` : `git switch -c feat/mon-sujet` (ou `fix/...`, `docs/...`).
3. **Implémenter** en respectant les règles ci-dessous, avec des changements ciblés et le style du code environnant.
4. **Tester** : relancez `test_runner.gd` et `test_scene.gd` ; ajoutez des assertions pour toute nouvelle logique non triviale (physique, items, sauvegarde, modes, contenu).
5. **Mettre à jour la documentation** concernée (`godot/README.md`, `docs/*`, wiki si règle de design).
6. **Commiter** en français, messages clairs et atomiques (ex. `fix(items): ...`, `feat(godot): ...`, `docs: ...`).
7. **Ouvrir une pull request** vers `main` avec : ce qui change, comment tester, captures/commandes exécutées, et les limites connues.

### Règles à ne jamais enfreindre

- **Hors-ligne uniquement** : aucun mode en ligne, serveur, compte, télémétrie, classement réseau, ni nœud `HTTPRequest`/`HTTPClient`/`WebSocket`/`ENet`/`Multiplayer`. Multijoueur local (écran partagé) seulement.
- **Aucune option payante** : pas d'IAP, pub, abonnement, monnaie premium, pass, loot box, DLC payant, ni écran d'achat. Tout se débloque en jouant.
- **Pas de produit web** : aucun preset Web ; le prototype PixiJS reste une référence/tag `web-prototype`.
- **Propriété intellectuelle** : inspiration uniquement sur les mécaniques génériques de Beach Buggy Racing / Mario Kart ; noms, personnages, circuits, items, textes, sons, musiques et assets 100 % originaux (voir `docs/legal/ip-review.md`).
- **Sauvegarde locale fiable** : fichier `user://dunerush_save.json`, lecture tolérante aux fichiers absents/corrompus, aucune donnée envoyée.
- **Pas de secrets** : ne committer ni clé API, ni token, ni `.env`.
- **Pas de gros binaires inutiles** : ne pas committer `godot/build/`, `godot/.godot/`, `node_modules/`, `dist/`.

### Pièges de développement Godot

- Godot 4.8 traite certaines inférences de type comme des erreurs : depuis une expression `Variant`, écrire `var x: float = ...` plutôt que `var x := ...`.
- Après ajout d'un script avec `class_name` ou d'un nouvel asset, relancer `godot --headless --path godot --import`.
- Le rendu est `gl_compatibility`, sans ombres ; l'option « réduire les secousses et particules » doit rester respectée (`reduce_motion`).
- Les tests headless ne valident pas le rendu visuel, le son, la manette ni le tactile : décrire ces vérifications dans la PR et cocher la checklist matériel de `docs/qa-godot.md` quand c'est possible.
- Les messages de commit, commentaires, textes de jeu et docs sont en français.

## 5. CI et publication

- Workflow `.github/workflows/godot.yml` : tests headless puis exports Linux/Windows/macOS/Android (iOS si secrets de signature), et contrôle d'absence de preset Web.
- Workflow `.github/workflows/deploy.yml` : déploiement du **prototype web de référence** sur GitHub Pages.
- **Ne pas publier ni déployer** (magasins, release, Pages) sans accord explicite d'un mainteneur ; la préparation est décrite dans [`docs/release-godot.md`](docs/release-godot.md).

## 6. Signaler un problème

Ouvrez une issue GitHub avec : version de Godot (`godot --version`), système, étapes de reproduction, comportement attendu/obtenu, logs ou sortie de test. Pour les bugs de gameplay, précisez le circuit, le mode, la classe cc et la difficulté.
