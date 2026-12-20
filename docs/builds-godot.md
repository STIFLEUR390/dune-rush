# Builds et CI — Dune Rush Godot (tâche n°38)

## 1. Prérequis local

- Godot **4.8-stable** (`godot --version` → `4.8.stable.official.6b1d9928d`) ; binaire attendu dans le `PATH` (`~/.local/bin/godot` sur la machine de build).
- Templates d'export 4.8 dans `~/.local/share/godot/export_templates/4.8.stable/` (Linux, Windows, macOS, Android, iOS). Le pack officiel contient aussi le web, mais **aucun preset Web n'existe** dans le projet.

## 2. Presets (`godot/export_presets.cfg`)

| Preset | Plateforme | Sortie | Notes |
|---|---|---|---|
| `Linux` | Linux x86_64 | `build/linux/dune-rush.x86_64` | PCK embarqué |
| `Windows Desktop` | Windows x86_64 | `build/windows/dune-rush.exe` | PCK embarqué, ressources non modifiées |
| `macOS` | macOS universel | `build/macos/dune-rush.zip` | identifiant `com.dunerush.game` |
| `Android` | Android arm64 | `build/android/dune-rush.apk` | `INTERNET=false`, `com.dunerush.game`, pas de Gradle custom |
| `iOS` | iOS | `build/ios/dune-rush.ipa` | `com.dunerush.game`, signature Apple requise |

Tous excluent `tests/*,docs/*,build/*`. Aucun preset `Web` ; le job CI `export-web-forbidden` échoue si un preset Web réapparaît.

## 3. Commandes locales

```bash
mkdir -p godot/build/linux godot/build/windows
godot --headless --path godot --import
godot --headless --path godot --export-release "Linux" godot/build/linux/dune-rush.x86_64
godot --headless --path godot --export-release "Windows Desktop" godot/build/windows/dune-rush.exe
./godot/build/linux/dune-rush.x86_64 --headless --quit-after 10
```

Résultats vérifiés le 20/12/2026 :

- `dune-rush.x86_64` : 72,6 Mo, code de sortie 0 en smoke headless (`--quit-after 10`).
- `dune-rush.exe` : 100 Mo (export réussi depuis Linux).

Android/iOS/macOS ne sont pas exportés sur cette machine (pas de Java/adb/Android SDK, pas de macOS/Xcode). Les builds sont délégués à la CI.

## 4. CI GitHub Actions (`.github/workflows/godot.yml`)

Déclencheurs : push sur `main` modifiant `godot/**` ou le workflow, pull request idem, `workflow_dispatch`.

1. **test** (ubuntu) : installe Godot 4.8 + templates, `--import`, `test_runner.gd`, `test_scene.gd`.
2. **export-desktop** (matrice, après `test`) :
   - Linux → artefact `dune-rush-linux`
   - Windows Desktop → artefact `dune-rush-windows`
   - macOS (runner `macos-latest`) → artefact `dune-rush-macos`
3. **export-android** (ubuntu, après `test`) : JDK 17 + Android SDK, `--export-debug "Android"` → artefact `dune-rush-android`.
4. **export-ios** (macos-latest, après `test`, uniquement si `secrets.IOS_TEAM_ID` défini) : `--export-release "iOS"` → artefact `dune-rush-ios`.
5. **export-web-forbidden** : vérifie l'absence de preset Web.

Point d'attention : la CI n'a pas été exécutée depuis cette machine (pas de push déclenché au moment de la rédaction). Les étapes locales Linux/Windows sont validées ; Android/iOS restent à confirmer au premier run CI.
