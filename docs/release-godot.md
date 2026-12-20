# Préparation release — Dune Rush Godot (tâche n°44)

Date : 20/12/2026. **Aucune publication n'est effectuée** : ce dossier prépare la release, la mise en ligne attend la validation et les comptes développeur (Apple/Google/itch.io).

## 1. État du produit

- Version Godot : 4.8-stable, projet `godot/`, scène `res://scenes/Main.tscn`.
- Builds vérifiés localement : Linux (`dune-rush.x86_64`, 72,6 Mo) et Windows (`dune-rush.exe`, 100 Mo). CI GitHub Actions verte (run `50600286253`) : artefacts Linux, Windows, macOS et APK Android debug produits ; iOS en attente des secrets de signature Apple.
- Mode de jeu : 100 % hors-ligne, solo + écran partagé 2 joueurs. Aucun réseau, aucune collecte.
- Modèle économique : **aucune option payante** (voir `docs/legal/zero-paid-checklist.md`).
- Crédits intégrés à l'écran Crédits du jeu et dans `godot/README.md`.

## 2. Packaging

1. Récupérer les artefacts CI (`dune-rush-linux`, `dune-rush-windows`, `dune-rush-macos`, `dune-rush-android`, `dune-rush-ios`).
2. Créer une release GitHub `v0.1.0-godot` (tag à créer après validation) avec :
   - `dune-rush-linux-x86_64.zip`
   - `dune-rush-windows-x86_64.zip`
   - `dune-rush-macos.zip`
   - `dune-rush-android.apk` (signé release pour les magasins)
3. Inclure `LICENSE` (code projet), la licence MIT de Godot, et `docs/legal/ip-review.md` + `docs/legal/zero-paid-checklist.md` dans l'archive source.

## 3. Fiches magasins / itch.io (brouillons)

**Titre** : Dune Rush
**Accroche** : Course kart arcade sur une île tropicale : driftez, sautez la rampe et semez la pagaille entre amis sur un seul écran.
**Description courte** : Jeu de course kart arcade original, hors-ligne, sans achat intégré. 5 circuits, 8 items, 4 pilotes, carrière, coupe, contre-la-montre avec fantôme et écran partagé 2 joueurs.
**Points clés** :
- 5 circuits (Plage des Surfers, Jungle Perdue, Dunes Dorées, Fjord de Glace, Base du Lagon)
- Drift 3 paliers + mini-turbo, turbo start, rampes et boost pads
- 8 items originaux + 4 pilotes à capacité spéciale
- Carrière 10 épreuves / 30 étoiles, Coupe Lagon, Contre-la-montre + fantôme local, Drift Attack, écran partagé 2 joueurs
- 100 % hors-ligne, aucune publicité, aucun achat, aucune monnaie premium, aucune collecte de données
**Classification** : tout public (pas de violence réaliste, pas de contenu choquant).
**Langue** : français.

## 4. Confidentialité

À publier tel quel (fichier `docs/legal/privacy-godot.md` à joindre) :

> Dune Rush ne collecte, ne stocke sur serveur et ne transmet aucune donnée personnelle. Le jeu fonctionne entièrement hors-ligne et ne contient aucun SDK publicitaire, d'analyse ou de réseau. La progression et les options sont enregistrées uniquement sur l'appareil, dans le dossier local `user://` du jeu ; supprimer ce fichier ou désinstaller le jeu efface ces données. Aucun compte n'est requis. Contact : à compléter avant publication.

## 5. Pré-vérification avant publication (à cocher)

- [ ] Exécuter les builds sur matériel réel desktop (Windows/Linux/macOS) : course complète, manette, 60 fps.
- [ ] Tester APK Android sur appareil (tactile, safe areas, haptique, 30+ fps, permission Internet absente du manifeste).
- [ ] Build iOS signé avec compte développeur Apple + TestFlight.
- [ ] Rejouer la checklist QA manuelle `docs/qa-godot.md`.
- [ ] Vérifier les crédits et licences dans l'écran Crédits + dépôt.
- [ ] Relire la revue IP (`docs/legal/ip-review.md`) et la checklist zéro payant (`docs/legal/zero-paid-checklist.md`).
- [ ] Remplir le contact de confidentialité et publier la fiche.
- [ ] **Accord explicite de l'utilisateur avant toute publication ou dépôt sur un magasin.**

## 6. Rollback

Les builds sont des artefacts CI immuables attachés au commit/tag ; en cas de régression, retirer l'artefact du magasin et republier le tag précédent. Aucun serveur ni sauvegarde distante n'est concerné.
