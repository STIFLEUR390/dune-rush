# Inspirations pour Dune Rush — synthèse et décisions

Cette page transforme les enseignements de [Beach Buggy Racing](BBR-Mecaniques.md)
et de [Mario Kart](Mario-Kart-Mecaniques.md) en **décisions concrètes** pour
Dune Rush. Chaque ligne est reliée à une tâche Kaneo.

## 1. Principes directeurs

1. **Fun immédiat** : accélérer, drifter, sauter et lancer un item doivent
   être compris en moins de 30 secondes.
2. **Course lisible** : pas d'écran surchargé ; les items ont des couleurs,
   des sons et des silhouettes reconnaissables.
3. **Récompenser la maîtrise** : le drift bien négocié et les raccourcis
   risqués doivent battre la chance seule.
4. **Chaos équitable** : les items renversent la course, mais chacun a un
   contre-jeu ou une fenêtre d'esquive.
5. **Sans option payante, hors-ligne, respectueux** : aucun achat intégré,
   aucune monnaie premium, aucune publicité, aucun abonnement, aucune collecte
   de données, aucun serveur, aucun compte. Tout se débloque en jouant
   (tâche n°47).

## 2. Tableau des mécaniques → décision

| Mécanique | Chez Beach Buggy Racing | Chez Mario Kart | Décision Dune Rush | Tâche |
|---|---|---|---|---|
| Conduite arcade tout-terrain | Physique permissive, sable/glace, sauts, objets destructibles | Kart lisible, poids et stats | Contrôleur GDScript maison, tuning en Resource, surfaces sable/route/boost | n°28 |
| Drift et boost | Power slide + boost à la relâche | Drift à 3 paliers, étincelles, contre-braquage, brake drifting | 2 paliers portés (+ évaluer 3e palier), couleurs et sons par palier, option frein en drift | n°28 |
| Turbo start | Accélérer au bon moment au décompte | Départ turbo classique | Fenêtre 0,25 s + calage 0,5 s (déjà testé) | n°28 |
| 2 slots d'items | 2 emplacements, usage avant/arrière | 2 slots, double boîtes | 2 slots + avant/arrière, double boîte en extension | n°29, n°35 |
| Distribution des items | Aléatoire pondéré par position | Pondérée par position et distance | Pondération par position testée statistiquement ; pas de tirage purement aléatoire | n°29, n°35 |
| Roster d'items | 44–45 power-ups, catégories offensif/défensif/piège | Banane, carapaces, champignon, étoile, éclair, Bill Balle… | 3 au MVP → 8–10 en extension, noms/effets originaux, un contre-jeu chacun | n°29, n°35 |
| Item qui cible le leader | Présent selon les power-ups | Carapace à épines très punitive | **Exclu** tel quel : effets de zone bornés et esquivables | n°35 |
| Capacités de pilotes | Capacité spéciale par pilote | Statistiques + objets propres | 3–4 pilotes originaux avec spéciale chargée + stats lisibles | n°35 |
| Raccourcis et hazards | Raccourcis cachés, rampes, créatures | Circuits à lignes multiples | 1 raccourci risqué par circuit, tremplin, barils, hazards originaux | n°27, n°34 |
| Hors-piste et déviation | Ralentit hors-piste ; hors limites / bloqué / contresens → reset au milieu de la route sans élan ; « Out of Bounds » / « Wrong Way » | Hors-piste ralentit et bloque le drift ; chute → Lakitu (délai, perte de temps, jusqu'à 3 pièces) ; contresens ~10–15 s → retourné | Voir [Comportement-Hors-Piste](Comportement-Hors-Piste.md) : hors-piste ×0,72 sans reset ; hors corridor 1,5 s → replacement, vitesse 30 %, invulnérabilité 1,5 s ; bloqué 2 s ; mauvais sens alerte 1 s / reset 4 s ; jamais de téléportation en avant ni devant une rampe | n°46 |
| Coupes et classes | Championnats, difficultés, handicaps | Coupes de 4, 50→200cc, Miroir | Coupe Lagon (4 circuits), 4 classes de vitesse, difficulté réglable, Miroir en extension | n°34 |
| Modes hors-ligne | Aventure, Drift Attack, défis, écran partagé | Grand Prix, Time Trial + ghost, Bataille, écran partagé | Aventure/Carrière, Contre-la-montre + fantôme local, Drift Attack, écran partagé 2 joueurs | n°36 |
| Règles personnalisées | Game Crafting (règles, modificateurs) | Options de course | Mode « règles personnalisées » local (Low Gravity, Big Tires, fausse boîte, nombre de tours) en V3 | n°45 |
| Améliorations de véhicule | Stats vitesse/accélération/handling/strength, paliers 250/500/1000HP (Fandom) | Combinaisons personnage/véhicule | Reporté en V3 : customisation légère par pièces débloquées en jouant, jamais contre paiement | n°45 |
| Accessibilité | Auto-accélération, difficulté, handicaps | Smart Steering, auto-accél. | Auto-accélération, aide trajectoire option (sans supprimer le drift récompensé), réduction des effets, remapping, haptique optionnelle | n°31, n°39 |
| Écran partagé local | 2–4 joueurs (jusqu'à 8 en règles perso) | Jusqu'à 4 joueurs | 2 joueurs locaux au lancement Godot | n°36 |
| Online / réseau | Tournois en ligne dans BBR2 | Modes en ligne | **Hors périmètre définitif** — aucun serveur, aucun compte | — |
| Options payantes | Free-to-play + gemmes achetables | Jeu payant, pas d'IAP | **Aucune option payante** : pas d'IAP, pas de gemmes achetables, pas de pub, pas d'abonnement, pas de DLC payant ; tout est déblocable en jouant | n°47 |

## 3. Ce qui distingue Dune Rush (identité originale)

- **Univers** : une île tropicale de surf et de tiki, un buggy « Riptide »,
  des pilotes et des items originaux (Turbo, Boule de plage, Huile…).
- **Gameplay** : arcade accessible, drift à paliers, tremplin de plage,
  2 slots d'items, raccourci sableux à barils.
- **Technique** : Godot 4.x, GDScript, GLB générés par Sculta, desktop
  (Windows/Linux/macOS) et mobile (Android/iOS), 60 fps desktop / 30+ fps
  mobile.
- **Éthique** : pas de online, pas de compte, pas de trackers, **aucune option
  payante** (pas d'achat intégré, pas de monnaie premium, pas de pub, pas
  d'abonnement, pas de DLC payant) ; tout le contenu est jouable hors-ligne et
  se débloque en jouant.

## 4. Garde-fous propriété intellectuelle

- **Idées non protégées** : un drift à paliers, un turbo start, deux slots
  d'items, une coupe de quatre circuits ou un fantôme en contre-la-montre sont
  des mécaniques génériques.
- **À ne jamais copier** : noms, personnages, circuits, logos, items, sons,
  musiques, interfaces, textes, assets 3D/2D de Beach Buggy Racing, Mario Kart
  ou de tout autre jeu.
- **Traçabilité** : chaque asset (modèle Sculta, image de référence, son,
  police) doit avoir une ligne de crédit et une licence dans le dépôt (tâche
  n°42).
- **Test du nom** : avant de figer un nom de pilote, circuit ou item, vérifier
  qu'il n'existe pas déjà dans une franchise connue.

## 5. Ce qu'on retient pour la suite

- Les **tâches Kaneo n°24 à n°47** couvrent la migration Godot, le portage du
  vertical slice, le comportement hors-piste/récupération (n°46), le contenu
  supplémentaire, les modes hors-ligne, les builds desktop/mobile, la QA, la
  revue « zéro option payante » (n°47) et la release (voir
  [Feuille-de-route-Desktop-Mobile](Feuille-de-route-Desktop-Mobile.md)).
- Le **vertical slice PixiJS** reste la référence de game feel : on doit
  retrouver les mêmes sensations (drift, turbo start, items, course en 3
  tours) dans Godot avant d'ajouter du contenu.
- Chaque nouvelle mécanique doit être **documentée dans ce wiki** avant d'être
  codée, avec sa source d'inspiration et sa déclinaison originale.
