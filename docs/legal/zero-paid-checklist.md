# Checklist « zéro option payante » — Dune Rush (tâche n°47)

Date : 20/12/2026. Périmètre : produit Godot (`godot/`), presets d'export, CI. Signée par l'équipe projet à partir des vérifications ci-dessous.

## 1. Engagements produit

- [x] **Aucun achat intégré (IAP)** : aucun SDK de facturation (`in_app_purchase`, `BillingClient`, `StoreKit`) dans `godot/src/`.
- [x] **Aucune monnaie premium** : la sauvegarde ne contient que des `coins` gagnés en course (pièces « coquillage d'or ») ; aucune clé `gems`/`premium`/`iap` (`SaveGame.default_data()`).
- [x] **Aucune publicité** : aucun SDK pub (`admob`, `applovin`, `ironsource`) ; aucun écran ou identifiant publicitaire.
- [x] **Aucun abonnement / pass / DLC payant / loot box** : aucun menu de boutique, aucun écran d'achat, aucun tirage payant ; les items en course sont gratuits et tirés par position.
- [x] **Déblocages uniquement en jouant** : pilotes Mako (3★), Nui (6★), Tala (9★) via étoiles de carrière ; livrée Corail à 30 pièces gagnées en course ; trophées de coupe gagnés à la course.
- [x] **Aucune option payante ne supprime une pénalité** : pas de réparation payante, pas de boost acheté, pas de contournement du hors-piste ou du replacement.

## 2. Vérifications automatiques

| Vérification | Où | Résultat |
|---|---|---|
| Clés payantes interdites dans `Content.ITEMS` / `Content.DRIVERS` (`price`, `cost`, `cost_gems`, `iap`, `purchase`, `buy_url`, `store_id`) | `godot/tests/test_runner.gd` (`test_content_and_audit`) | OK |
| Sauvegarde par défaut sans `gems`, `premium`, `iap` | `test_runner.gd` | OK |
| Analyse de `res://src` : absence de `in_app_purchase`, `admob`, `applovin`, `ironsource`, `billingclient`, `storekit` | `test_runner.gd` | OK |
| Analyse de `res://src` : absence de tout client réseau (`httprequest`, `httpclient`, `websocketpeer`, `enetmultiplayer`, `multiplayerpeer`) | `test_runner.gd` | OK |
| Permission Android `INTERNET` désactivée | `godot/export_presets.cfg` (`permissions/internet=false`) | OK |
| Aucun preset Web dans le produit | `godot/export_presets.cfg` + job CI `export-web-forbidden` | OK |
| Parcours UI sans écran d'achat/boutique : titre, sélection, carrière, options, crédits, course, pause, résultats, coupe | `godot/tests/test_scene.gd` (42 assertions) | OK |

Commandes exécutées :

```bash
grep -rniE "admob|ironsource|unityads|google play billing|in-app|iap|purchase|paywall|lootbox|loot box|premium currency|HTTPRequest|HTTPClient|WebSocket|ENet|Multiplayer|internet" \
  godot/src godot/project.godot godot/export_presets.cfg
# seul résultat : godot/export_presets.cfg: permissions/internet=false
godot --headless --path godot --script res://tests/test_runner.gd
# => 1201 passed, 0 failed
```

## 3. Point de vigilance

Le dépôt contient aussi l'ancien prototype web PixiJS (`src/` à la racine, `package.json`) conservé comme référence/tag `web-prototype`. Il ne fait pas partie du produit final et ne contient lui non plus aucune option payante. Les prochains ajouts de contenu (backlog V3) doivent rester gratuits et hors-ligne.

## 4. Déclaration

Le produit Godot Dune Rush ne comporte aucune option payante, aucune publicité, aucun abonnement, aucun achat intégré, aucune monnaie premium, aucun DLC payant ni loot box. Tous les contenus et déblocages s'obtiennent en jouant, hors-ligne.
