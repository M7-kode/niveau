# NIVEAU

Jeu vidéo 3D sous Godot 4.8 (GDScript, rendu Compatibility). Un bateau en papier traverse seul une maison inondée ; le joueur ne contrôle que le niveau de l'eau.

## Où sont les choses
- `jeu/` : projet Godot. `jeu.gd` relie tout ; `partie.gd` (calcul), `eau.gd`, `bateau.gd` (collisions, naufrage), `piece.gd` (décor), `conseil.gd` (phrases d'échec), `menu_eau.gd` (titre et pause), `ecran_*.gd`, `interface.gd`, `sons.gd`, `sauvegarde.gd`, `reglages.gd` (toutes les valeurs, dont `DIFFICULTE`), `niveaux/*.json`.
- `ecrans/` : images de référence de chaque écran, en 1600 x 900.
- `theme/niveau_theme.json` : couleurs, tailles, durées. Ne pas inventer d'autres valeurs.
- `logo/`, `icones/`, `polices/`, `textures/`, `sons/`, `particules/` : à copier dans `jeu/` quand on en a besoin.
- `blender/` : scripts qui construisent les pièces et les textures.
- `site/` : le site (https://niveau-jeu.pages.dev), HTML/CSS/JS sans construction. Publier : `npx wrangler pages deploy site --project-name niveau-jeu --branch main`. Vidéo : `jeu/essais/film.gd`.
- Dépôt public : https://github.com/M7-kode/niveau ; les archives du jeu vont dans les « releases », avec les mêmes noms de fichiers (le site pointe vers la dernière).
- `documents/` (hors du dépôt : coordonnées personnelles) : brand book, interfaces, dossier technique, catalogue d'assets (PDF).

## Commandes
Godot 4.7.2 est dans `~/.local/opt/godot-4.7.2/` (pas dans le PATH ; `/usr/bin/godot3` est trop ancien).
- Tout tester d'un coup, en quelques secondes : `./outils/tester.sh` (dont `essais/parcours.gd` : partie entière au clavier et à la manette, menus compris)
- Exporter et archiver : `./outils/exporter.sh`. Lire les journaux d'essais : `python3 outils/bilan.py`
- Difficulté mesurée par un joueur simulé : `--headless --script res://essais/difficulte.gd`
- Captures, fluidité, niveaux sonores : `jeu/essais/captures.gd`, `fluidite.gd`, `ecoute.gd` (ouvrent une fenêtre).
- Première ouverture : `godot --headless --path jeu --import`
- Test obligatoire après chaque changement, aux trois vitesses :
  `godot --headless --path jeu -- --autotest --courant=lente|normale|rapide`
  Réussi si la sortie contient « est traversée » et si le code de retour est 0.

## Règles du code
- Le calcul du jeu va dans `_physics_process` et ne lit jamais l'image. L'affichage va dans `_process` et ne change jamais le calcul.
- Toute valeur qui se règle va dans `reglages.gd` ou dans un fichier de niveau.
- Pas de lecture de profondeur ni d'effet plein écran dans les shaders : la machine cible a une puce Intel de 4e génération et 8 Go de mémoire.
- Budget par pièce : 12 000 triangles, 20 matières, 3 lampes dont une seule avec ombres.
- Noms de fichiers, variables et commentaires en français, sans accents dans les noms.

## Règles visuelles
- Une seule ligne d'eau par écran. Au-dessus : couleurs sèches. En dessous : couleurs mouillées, décalées vers la droite.
- L'interface se pose dans l'épaisseur des murs, jamais devant le bateau.
- Aucun coin arrondi, aucune ombre portée, aucun dégradé. Pas de texte tout en capitales.
- Contraste de 4,5 au moins pour chaque texte. Jamais d'information par la seule couleur.
- Textes : tutoiement, présent, moins de douze mots, aucun point d'exclamation. Dire ce qui s'est passé, puis quoi faire.

## Assets
- Accepter seulement CC0, MIT, OFL ou CC BY. Refuser NC, ND et SA.
- Noter chaque ajout dans `CREDITS.md`.

## Son
- Seulement de vrais enregistrements (CC0 ou CC BY). Jamais de son fabriqué par du code ni de MIDI.
- L'eau s'entend tout le temps, menus compris.

## État
Fait : les quatre pièces jouables, menus, réglages, maison, sauvegarde, son, exports dans `livraison/`.
Une idée par pièce : cuisine (dessous puis dessus), bibliothèque (monter vite, livres), chambre (bouger doucement, canard), grenier (prévoir, caisses à cote peinte).
À faire : essais avec trois personnes (voir `VERIFICATION.md`), vraie manette en main, version Windows à lancer pour de vrai.
Les valeurs de `reglages.gd` ont changé depuis le dossier PDF : c'est le code qui fait foi.
