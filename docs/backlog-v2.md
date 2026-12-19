# Backlog V2 — après le vertical slice

Priorisé après playtest du vertical slice (GDD §13 : ces éléments sont
explicitement hors-scope MVP).

## Priorité 1 — confort et rejouabilité

1. **Mode 2 joueurs écran partagé** (local) : 2 View3D côte à côte ou 1 scène
   avec 2 caméras, contrôles clavier + gamepad, grille de 6 karts. Risque :
   coût remplissage ×2, prévoir qualité adaptative par vue.
2. **Records fantômes (ghosts)** : enregistrer position/cap échantillonnés du
   meilleur tour et rejouer un kart translucide ; stockage local.
3. **Pistes supplémentaires** : jungle, désert/route, glace — réutiliser
   `Track` (JSON de points + thème) et 3–4 modèles Sculta par thème.
4. **Power-ups additionnels** : cocon-roquette (guidé), bouclier bulle,
   éclair, pastèque-mine ; étendre `rollItem` et les pools d'effets.

## Priorité 2 — méta et contenu

5. **Carrière / coupe** : carte d'îles, 12 événements, étoiles (position +
   temps), déverrouillages de circuits/livrées/power-ups, sauvegarde v2.
6. **Boutique et améliorations légères** : moteur/adhérence/boost par pièces
   (plafonnées pour garder l'équilibre), 3–4 livrées par buggy.
7. **Spéciales de personnages** : 2–3 pilotes, jauge chargée par drift/pièces,
   effet dédié (tempête de sable, vague, etc.).
8. **Défis quotidiens** et table des temps locaux.

## Priorité 3 — technique et diffusion

9. **Multijoueur en ligne** (WebRTC/WebSocket + serveur autoritaire léger) :
   hors-scope tant que le solo n'est pas validé.
10. **Classements en ligne** et comptes (optionnelles, respect vie privée).
11. **Éditeur de circuit** (spline + validation corridors) et export JSON.
12. **Audio enrichi** : musique produite ou libre de droits, voix de départ.

## Dette technique / améliorations connues

- Remplacer les types `@pixi/3d` 0.x par une version stable dès disponibilité.
- Ombres portées sur machines GPUConfirmées (option graphique) et LODs.
- Tests E2E CI complets (scénario agent-browser rejouable) et couverture UI.
- Internationalisation (FR/EN) des textes DOM.
