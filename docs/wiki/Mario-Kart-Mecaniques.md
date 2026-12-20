# Mécaniques de Mario Kart à s'inspirer

Mario Kart est la référence du genre kart : comprendre ses ressorts aide à
choisir ce qui rend une course **juste, lisible et palpitante**. On parle ici
de **mécaniques génériques** ; aucun nom, personnage, circuit, objet ou asset
Nintendo ne sera utilisé dans Dune Rush.

Sources principales : les bases officielles Nintendo, le *Super Mario Wiki* et
le **Mario Kart Racing Wiki (Fandom)** (`mariokart.fandom.com`, base
communautaire centrée sur la série Mario Kart depuis 2007), dont les pages
*Drift*, *Mini-Turbo*, *Lakitu*, *Wrong Way*, *Item Box*, *Double Item Box*,
*Smart Steering*, *Engine Class*, *Grand Prix*, *Battle Mode*, *Fake Item Box*,
*Spiny Shell*, *Super Horn*, *Bullet Bill*, *Starman* et *Ultra Shortcut* ont
été consultées le 20/12/2026. Les détails issus de cette source sont signalés
« (Fandom) ».

## 1. Drift, dérapage et mini-turbos

- **Déclenchement** : en tournant, on maintient la touche de drift (souvent
  avec un petit saut d'entrée — « hop » — dans la série) ; le kart glisse et
  son nez pointe vers l'intérieur du virage.
- **Contrôle** : braquer vers l'intérieur resserre la trajectoire ; contre-
  braquer élargit la courbe. On peut donc ajuster sa ligne en continu.
- **Charge en paliers visibles** : dans *Mario Kart 8 Deluxe*, les étincelles
  passent par **3 niveaux** — bleu (Mini-Turbo), orange (Super Mini-Turbo),
  rose/violet (Ultra Mini-Turbo) — puis on relâche pour obtenir un boost dont
  la durée dépend du palier. Le troisième palier est désactivé quand
  l'assistance de direction (« Smart Steering ») est active.
- **200cc** : la vitesse élevée oblige à freiner pendant le drift (« brake
  drifting ») pour rester sur la piste sans annuler le boost.
- **Équilibre** : tenir un drift plus longtemps n'est pas toujours optimal ;
  un virage court se négocie mieux avec un palier 1 propre qu'en cherchant le
  palier 3 et en touchant le mur.

### Précisions du Mario Kart Racing Wiki (Fandom)

- **Nom historique** : le drift s'appelait *powersliding* avant *Mario Kart
  Wii* ; dans la plupart des épisodes, on amorce un petit saut avant de
  tourner, puis on maintient le dérapage.
- **Signaux de charge** : la fumée passe du blanc au jaune puis à
  l'orange/rouge selon les épisodes ; dans *Mario Kart 8 Deluxe*, les
  étincelles passent par **3 niveaux** (bleu, orange, rose/violet) et
  l'Ultra Mini-Turbo (3e niveau) est désactivé quand l'assistance de direction
  (*Smart Steering*) est active.
- **Variantes selon les épisodes** : dans *Super Mario Kart*, un drift continu
  d'environ 3 s donne le mini-turbo ; dans *Mario Kart 64*, on alterne
  contre-braquage / retour dans le sens du virage pour faire jaunir la fumée ;
  les jeux suivants ont chacune leur timing.
- **Smart Steering** (Fandom) : en mode assisté, le kart suit le bord de la
  piste et **ne peut plus sortir dans le hors-piste**, mais l'Ultra Mini-Turbo
  et les raccourcis hors-piste deviennent inaccessibles.

### Ce qu'on retient

- Notre prototype a **2 paliers** (0,6 s / 1,4 s) et un drift maintenu tant
  qu'on appuie sur la gâchette. En Godot (tâche n°28), évaluer un **3e palier**
  pour les longs virages, avec des **couleurs d'étincelles** et un son par
  palier.
- Ajouter un **petit saut d'entrée** visuel/facultatif au déclenchement du
  drift pour la lisibilité.
- Prévoir une **classe extrême** (vitesse max élevée) où un freinage pendant le
  drift aide à rester sur la piste.
- L'assistance ne doit pas casser la récompense du drift : si on propose une
  aide à la trajectoire, la limiter aux joueurs débutants (option).

## 2. Items : philosophie et boîte à outils

- **2 emplacements** : on stocke deux items et on choisit lequel utiliser,
  ce qui permet de garder une défense en réserve. Les **double boîtes**
  remplissent les deux slots d'un coup.
- **Distribution pondérée par position** : la probabilité de recevoir les
  items puissants dépend du classement (et, dans MK8D, de la distance) ; plus
  on est loin de la première place, plus on a de chances d'obtenir une étoile,
  un Bill Balle ou une carapace à épines. Le leader reçoit surtout des pièces
  et des peaux de banane.
- **Rôles emblématiques** (à transposer avec nos propres items) :
  - **Piège défensif** : banane (posée ou traînée derrière pour bloquer une
    attaque) ;
  - **Projectile à ricochet** : carapace verte (rebondit sur les murs) ;
  - **Projectile guidé** : carapace rouge (suit le kart devant) ;
  - **Frappe du leader** : carapace bleue/à épines (vise le premier, peut
    toucher les karts sur son passage ou à l'explosion ; le Super Klaxon peut
    la détruire) — mécanique très punitive, à manier avec prudence ;
  - **Boost** : champignon (accélération immédiate, permet de couper hors-
    piste) ;
  - **Invincibilité + vitesse** : étoile ;
  - **Transformation guidée** : Bill Balle (le kart file automatiquement) ;
  - **Gêne visuelle** : Bloopers (encre à l'écran des adversaires devant) ;
  - **Armes multiples** : Fleur de feu, Plante Piranha, Boomerang, Crazy 8…
- **Lecture / contre-jeu** : chaque item a une contre-mesure ou une fenêtre
  d'esquive ; les sons et effets sont immédiatement reconnaissables.

### Précisions du Mario Kart Racing Wiki (Fandom)

- **Item Box** : le tirage est pondéré par la position — les derniers ont plus
  de chances de recevoir des objets puissants (étoile, Bullet Bill, etc.), les
  premiers des objets défensifs/simples (banane, carapace verte). Les joueurs
  au milieu reçoivent des items intermédiaires.
- **Double Item Box** : apparaît dans *Double Dash!!* et *Mario Kart 8 Deluxe* ;
  elle remplit les **deux emplacements** (un par personnage dans *Double
  Dash!!*, deux items en solo dans MK8D) et se trouve souvent dans les
  raccourcis.
- **Fake Item Box** : fausse boîte (question mark à l'envers) qui agit comme
  une mine et retourne le kart ; plutôt donnée aux premiers ; absente des
  épisodes récents.
- **Objets de rattrapage / défense** : *Starman* (invincibilité + vitesse),
  *Bullet Bill* (transformation guidée très rapide, surtout obtenue en fond de
  peloton), *Super Horn* (onde de choc qui bloque les objets entrants, y
  compris la carapace à épines), *Spiny Shell* (vise le leader — mécanique
  emblématique mais très punitive, que nous n'incluons pas telle quelle).
- **Équilibrage** : dans *Mario Kart 8 Deluxe*, la distribution des items
  dépend de la distance **et** du classement (MarioWiki), alors que les
  épisodes précédents se basaient surtout sur la distance.

### Ce qu'on retient

- Garder **2 slots**, les **boîtes à deux items** (plus tard), et une
  **pondération par position** claire, testée statistiquement.
- Reprendre la **banane traînée derrière** comme idée de défense active pour
  certains items (à intégrer dans l'extension d'items, tâche n°35).
- **Ne pas inclure de carapace bleue** ou d'item inévitable qui ne fait que
  punir le leader : nos items de zone (Éclair de plage) restent esquivables
  ou bornés.
- Un item = un contre-jeu documenté + un feedback fort (tâche n°35).

## 3. Structure de jeu et progression

- **Coupes** : 4 circuits par coupe, classement aux points, trophées.
- **Classes moteur** : 50cc, 100cc, 150cc, 200cc, et mode **Miroir** (circuits
  inversés) ; chaque classe change la vitesse, la difficulté et parfois les
  trajectoires des IA.
- **Modes** : Grand Prix, Contre-la-montre (avec fantômes), Bataille, etc.
  (*Mario Kart 8 Deluxe* a aussi un mode Bataille et des options en ligne —
  hors de notre périmètre).
- **Assistances** : direction assistée (« Smart Steering »), auto-accélération,
  options d'affichage ; utiles pour les débutants et l'accessibilité.
- **Multijoueur local** : écran partagé jusqu'à 4 joueurs sur console.
- **Personnages et véhicules** : stats différentes (vitesse, accélération,
  maniabilité, poids, mini-turbo…) ; les combinaisons pèsent sur le drift et
  la prise de virage.

### Ce qu'on retient

- Adopter des **coupes de 4 courses** (coupe « Lagon » au lancement) + classes
  de vitesse (tâche n°34) : 50cc/100cc/150cc/200cc ou 4 difficultés nommées
  différemment (Facile / Normal / Difficile / Extrême).
- Prévoir un mode **Miroir** local (circuits retournés) comme extension
  rejouable à faible coût.
- **Contre-la-montre avec fantôme local** et **écran partagé 2 joueurs**
  (tâche n°36) ; rien en ligne.
- **Personnages avec stats et capacités** : 3–4 pilotes au lancement, lisibles
  (Vitesse / Accélération / Drift / Défense) plutôt que 15 personnages
  déséquilibrés (tâche n°35).
- **Assistances à l'accessibilité** : auto-accélération, aide à la trajectoire
  (option), réduction des effets (tâche n°39).

## 3 bis. Hors-piste, chute, mauvais sens et assistances (Fandom + Nintendo)

- **Hors-piste** : herbe, sable, neige ou terre ralentissent fortement le kart
  et **empêchent de drifter** ; un champignon ou l'étoile permettent de
  traverser le hors-piste sans ralentir (guide officiel Nintendo / Prima). Des
  tuyaux ou obstacles placés dans le hors-piste arrêtent net un kart qui tente
  de couper (Prima).
- **Chute / hors limites** : tomber dans le vide, l'eau profonde ou la lave
  fait intervenir **Lakitu**, qui repêche le kart à la pêche et le repose sur
  la piste après un court délai, sans élan ; on perd beaucoup de temps, et
  dans plusieurs épisodes (Super Mario Kart, Super Circuit, MK7, MK8, MK8 Deluxe)
  Lakitu prélève jusqu'à **3 pièces** (MarioWiki/Fandom). Taper l'accélérateur
  à l'atterrissage après la dépose donne un petit **recovery boost** (Fandom).
- **Mauvais sens** : Lakitu affiche un panneau « Wrong Way » ; dans MK8/MK8
  Deluxe, après environ **10 à 15 s** à contresens, il retourne le kart dans le
  bon sens (Fandom, pages *Wrong Way* et *Lakitu*).
- **Ultra Shortcut** : certains raccourcis sautent un checkpoint clé ; ils sont
  considérés comme des glitches dans certaines catégories de speedrun (Fandom)
  — le jeu valide donc les tours par checkpoints, comme nous.
- **Smart Steering** : empêche de sortir de la route, au prix de l'Ultra
  Mini-Turbo et de l'accès aux raccourcis hors-piste (Fandom).

➡️ Détail comparé, sources et **spécification chiffrée Dune Rush** (chrono
hors corridor, replacement, vitesse réduite, mauvais sens, kart bloqué) :
[Comportement-Hors-Piste](Comportement-Hors-Piste.md) (tâche Kaneo n°46).

## 4. Ce qu'on ne copie pas

- Aucun nom, personnage, circuit, objet, musique, logo ou interface de
  Nintendo.
- Pas de carapace bleue « inévitable », pas de modes en ligne.
- Pas de système de pièces monétisé ou de battle pass.

## 5. Résumé des idées retenues

| Mécanique Mario Kart | Décision Dune Rush | Tâche Kaneo |
|---|---|---|
| Drift 3 paliers avec étincelles | Évaluer un 3e palier + couleurs/sons par palier (base 2 paliers déjà là) | n°28 |
| Hop d'entrée de drift | Petit saut visuel au déclenchement (option) | n°28 |
| Brake drifting en 200cc | Classe extrême où freiner en drift aide à tourner | n°28, n°34 |
| Double boîte / 2 slots | 2 slots conservés ; double boîte en extension | n°35 |
| Pondération par position (+ distance) | Pondération position déjà là, à affiner et tester | n°29, n°35 |
| Banane traînée derrière | Défense active pour certains items | n°35 |
| Item qui cible le leader | Remplacé par des effets de zone esquivables (pas de punition inévitable) | n°35 |
| Coupes de 4 circuits + classes cc + Miroir | Coupe Lagon + classes de vitesse + Miroir | n°34 |
| Assistances (direction, auto-accél.) | Options d'accessibilité + handicaps | n°31, n°39 |
| Écran partagé local | Mode 2 joueurs local | n°36 |
