extends SceneTree
## Tests sans écran : godot --headless --path jeu --script res://essais/tests.gd

var rates := 0
var faits := 0

func verifier(ok: bool, quoi: String) -> void:
	faits += 1
	if not ok:
		rates += 1
		print("RATÉ  ", quoi)

func _initialize() -> void:
	Commandes.installer()
	_conseils()
	_livres()
	_canard()
	_caisses()
	_sauvegarde()
	_progression()
	_touches()
	print("%d vérifications, %d ratées" % [faits, rates])
	quit(1 if rates else 0)

## Le niveau conseillé doit laisser passer le bateau sur toute la longueur de l'obstacle.
func _conseils() -> void:
	for id in EcranMaison.PIECES:
		var n := Piece.lire(id)
		if n.is_empty():
			continue
		for o in n.obstacles:
			var utile := Conseil.niveau_utile(n, o)
			var phrase := Conseil.phrase(n, o)
			print("  ", Conseil.titre(o), " ", phrase)
			var x: float = o.x[0]
			while x <= o.x[1]:
				var gene: Array = n.obstacles.filter(func(q): return q.x[1] > o.x[0] and q.x[0] < o.x[1])
				var t := Bateau.collision(x, utile / 100.0, gene)
				if not t.is_empty():
					verifier(false, "%s, conseil %d cm : touche %s en x=%.2f" % [o.nom, utile, t.nom, x])
					break
				x += 0.02
			verifier(x > o.x[1], "conseil pour %s" % o.nom)
			for p in phrase.split(". "):
				verifier(p.split(" ").size() <= 12, "phrase trop longue : " + p)
			verifier(not "!" in phrase, "point d'exclamation")

func _livres() -> void:
	var p := Partie.new()
	p.eau = Eau.new()
	var n := {"depart": {"x": 0.0, "eau": 1.0}, "arrivee_x": 99.0, "obstacles": [], "livres": [1.5], "solution": [[0.0, 1.0]]}
	p.auto = true
	p.preparer(n)
	while p.x < 1.5:
		p._physics_process(1.0 / 60.0)
	verifier(p.livres[0].touche, "eau immobile : le livre est touché")
	verifier(p.papier < 1.0 - Reglages.DIFFICULTE.normale.livre, "un livre touché mouille le papier")
	n.solution = [[0.0, 1.0], [0.5, 1.8]]
	p.preparer(n)
	while p.x < 3.0:
		p._physics_process(1.0 / 60.0)
	verifier(not p.livres[0].touche, "eau montée vite : le bateau passe au-dessus du livre")
	p.eau.free()
	p.free()

func _sauvegarde() -> void:
	var c := "user://essai_tests.json"
	var a := Sauvegarde.new()
	a.chemin = c
	a.noter_echec("cuisine", "coulé sur l’évier")
	a.noter_reussite("cuisine", 0.71)
	a.noter_reussite("cuisine", 0.60)
	a.reglages.musique = 25
	a.ecrire()
	var b := Sauvegarde.new()
	b.chemin = c
	b.lire()
	verifier(not b.premiere_fois, "partie retrouvée")
	verifier(b.pieces.cuisine.traversee and int(b.pieces.cuisine.meilleur) == 71, "meilleur papier gardé")
	verifier(int(b.pieces.cuisine.essais) == 3, "essais comptés")
	verifier(int(b.reglages.musique) == 25, "réglages gardés")
	for mauvais in ["{abîmé", "[]", '{"version":99,"pieces":{},"reglages":{}}', '{"version":1,"pieces":[],"reglages":{}}']:
		var f := FileAccess.open(c, FileAccess.WRITE)
		f.store_string(mauvais)
		f.close()
		var d := Sauvegarde.new()
		d.chemin = c
		d.lire()
		verifier(d.pieces.is_empty() and d.reglages.courant == "normale", "fichier refusé : " + mauvais)
		verifier(FileAccess.file_exists(c + ".copie"), "copie gardée")
	for x in [c, c + ".copie"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(x))

func _progression() -> void:
	verifier(EcranMaison.prochaine({}) == "cuisine", "on commence par la cuisine")
	verifier(not EcranMaison.ouverte("bibliotheque", {}), "bibliothèque fermée au départ")
	var p := {"cuisine": {"traversee": true}}
	verifier(EcranMaison.prochaine(p) == "bibliotheque", "la bibliothèque s'ouvre")
	p["bibliotheque"] = {"traversee": true}
	verifier(EcranMaison.existe(EcranMaison.prochaine(p)), "la prochaine pièce existe toujours")

func _touches() -> void:
	verifier(not Commandes.modifier("monter", KEY_ESCAPE), "touche déjà prise refusée")
	verifier(Commandes.modifier("monter", KEY_I), "nouvelle touche acceptée")
	var e := InputEventKey.new()
	e.physical_keycode = KEY_I
	verifier(InputMap.event_is_action(e, "monter"), "nouvelle touche active")
	Commandes.appliquer(Commandes.DEFAUT)

func _partie(n: Dictionary) -> Partie:
	var p := Partie.new()
	p.eau = Eau.new()
	p.auto = true
	p.preparer(n)
	return p

func _canard() -> void:
	for doux in [0.5, 1.0]:
		var n := {"depart": {"x": 0.0, "eau": 1.0}, "arrivee_x": 99.0, "obstacles": [], "canard": true, "douceur": doux, "solution": [[0.0, 1.0], [0.5, 2.5]]}
		var p := _partie(n)
		var coups := [0]
		p.canard_pousse.connect(func(): coups[0] += 1)
		while p.x < 2.0:
			p._physics_process(1.0 / 60.0)
		verifier((coups[0] == 0) == (doux < 1.0), "canard, douceur %.1f : %d coups" % [doux, coups[0]])
		p.eau.free()
		p.free()

func _caisses() -> void:
	for d in [[0.5, false], [0.62, false], [0.8, true]]:
		var n := {"depart": {"x": 0.0, "eau": d[0]}, "arrivee_x": 3.0, "obstacles": [], "solution": [[0.0, d[0]]],
			"caisses": [{"nom": "la caisse", "x": 2.0 if d[0] > 0.7 else 1.0, "cote": 0.6, "haut": 0.62}]}
		var p := _partie(n)
		while p.etat == Partie.NAVIGUE:
			p._physics_process(1.0 / 60.0)
		verifier((p.etat == Partie.TRAVERSEE) == d[1], "caisse, eau à %.2f" % d[0])
		p.eau.free()
		p.free()
