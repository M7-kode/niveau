# Avant chaque envoi

- [ ] `./outils/tester.sh` affiche « TOUT PASSE ».
- [ ] Une partie complète au clavier, une à la manette, une à la souris (molette).
- [ ] Une partie son coupé, une avec « Réduire les secousses et les flashs ».
- [ ] « Contraste renforcé » : les obstacles rayés se distinguent bien.
- [ ] Fluide sur le PC le plus lent que tu as sous la main.
- [ ] Fermer pendant une pièce, rouvrir : la progression est là.
- [ ] Une personne qui n'a jamais vu le jeu traverse la cuisine sans ton aide.
- [ ] Trois personnes disent sans aide ce qu'elles ont touché.
- [ ] `CREDITS.md` contient chaque fichier ajouté.

## Exporter
`./outils/exporter.sh` fait les deux versions et les archives à envoyer, dans `livraison/`.

## Essais avec des joueurs
Le jeu note chaque essai dans `niveau_journal.csv` (emplacement dans `livraison/LISEZ-MOI.txt`). Rien n'est envoyé.
`python3 outils/bilan.py awa.csv koffi.csv` donne, par pièce, les réussites, les causes de naufrage et le nombre d'essais avant la première réussite.
