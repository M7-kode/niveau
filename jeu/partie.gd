class_name Partie extends Node
## Le calcul du jeu : départ, eau, bateau, livres, contact, réussite. Ne lit jamais l'image.

signal partie_lancee
signal papier_touche(obstacle: Dictionary)
signal papier_detrempe
signal livre_touche(indice: int)
signal canard_pousse
signal caisse_flotte(indice: int)
signal piece_traversee

enum { ATTENTE, NAVIGUE, COULE, TRAVERSEE }

var niveau: Dictionary
var eau: Eau
var courant := "normale"
var auto := false                # le jeu suit la solution du fichier de niveau
var etat := ATTENTE
var x := 0.0
var papier := 1.0
var duree := 0.0                 # temps joué depuis le premier appui
var frein := 0.0                 # temps de freinage restant
var recul := 0.0                 # temps de recul restant
var livres: Array[Dictionary] = []  # {x, y, touche}
var canard := {}                 # {x, enerve, repos}, vide s'il n'y en a pas
var caisses: Array[Dictionary] = []  # {x, z, y, cote, haut, flotte, nom}

func preparer(donnees: Dictionary) -> void:
	niveau = donnees
	recommencer()

func recommencer() -> void:
	x = niveau.depart.x
	papier = 1.0
	duree = 0.0
	frein = 0.0
	recul = 0.0
	eau.placer(niveau.depart.eau)
	livres.clear()
	for l in niveau.get("livres", []):
		livres.append({"x": l, "y": eau.niveau, "touche": false})
	canard = {"x": x + Reglages.CANARD_AVANCE, "enerve": false, "repos": 0.0} if niveau.get("canard", false) else {}
	caisses.clear()
	for c in niveau.get("caisses", []):
		caisses.append({"x": c.x, "z": Bateau.COULOIR, "y": 0.0, "cote": c.cote, "haut": c.haut, "flotte": false, "nom": c.nom})
	etat = NAVIGUE if auto else ATTENTE

func _physics_process(delta: float) -> void:
	if niveau.is_empty() or etat == COULE or etat == TRAVERSEE:
		return
	var sens := _sens()
	if etat == ATTENTE:
		if sens == 0.0:
			return
		etat = NAVIGUE
		partie_lancee.emit()
	duree += delta
	eau.avancer(sens, delta)
	var d: Dictionary = Reglages.DIFFICULTE[courant]
	var avancee := clampf(inverse_lerp(niveau.depart.x, niveau.arrivee_x, x), 0.0, 1.0)
	var vitesse: float = Reglages.COURANT[courant] * lerpf(1.0, d.renfort, avancee)
	if frein > 0.0:
		frein = maxf(0.0, frein - delta)
		vitesse *= Reglages.FREIN
	if recul > 0.0:
		recul = maxf(0.0, recul - delta)
		vitesse = -Reglages.RECUL_VITESSE
	x = maxf(x + vitesse * delta, niveau.depart.x)
	papier = maxf(0.0, papier - delta / d.papier)
	_avancer_livres(delta)
	_avancer_canard(vitesse, delta)
	_avancer_caisses(delta)
	var touche := Bateau.collision(x, eau.niveau, niveau.obstacles + _caisses_dans_le_couloir())
	if not touche.is_empty():
		etat = COULE
		papier_touche.emit(touche)
	elif papier <= 0.0:
		etat = COULE
		papier_detrempe.emit()
	elif x >= niveau.arrivee_x:
		etat = TRAVERSEE
		piece_traversee.emit()

func _sens() -> float:
	if auto:
		var doux: float = niveau.get("douceur", 1.0)     # part de vitesse que s'autorise la solution
		return clampf((Conseil.solution(niveau, x) - eau.niveau) * 6.0, -doux, doux)
	return Commandes.sens()

## Un livre trempé tombe avec l'eau, mais remonte lentement : on passe au-dessus en montant vite.
func _avancer_livres(delta: float) -> void:
	for i in livres.size():
		var l := livres[i]
		l.y = minf(eau.niveau, l.y + Reglages.LIVRE_REMONTE * delta)
		if not l.touche and Bateau.touche_livre(x, eau.niveau, l):
			l.touche = true
			frein = Reglages.FREIN_DUREE
			papier = maxf(0.0, papier - Reglages.DIFFICULTE[courant].livre)
			livre_touche.emit(i)

## Tranquille, le canard nage devant. Si l'eau bouge vite, il fonce sur le bateau et le repousse.
func _avancer_canard(vitesse: float, delta: float) -> void:
	if canard.is_empty():
		return
	canard.repos = maxf(0.0, canard.repos - delta)
	canard.enerve = canard.repos == 0.0 and absf(eau.vitesse) > Reglages.DIFFICULTE[courant].canard
	if canard.enerve:
		canard.x -= Reglages.CANARD_CHARGE * delta
	else:
		canard.x = move_toward(canard.x, x + Reglages.CANARD_AVANCE, (maxf(vitesse, 0.0) + Reglages.CANARD_NAGE) * delta)
	var contact := x + Reglages.COQUE_DEMI + Reglages.CANARD_DEMI
	if canard.x < contact:
		canard.x = contact
		if canard.enerve:
			canard.repos = Reglages.CANARD_REPOS
			canard.enerve = false
			recul = Reglages.RECUL
			papier = maxf(0.0, papier - Reglages.DIFFICULTE[courant].livre * 0.5)
			canard_pousse.emit()

## Sous sa cote, une caisse est posée et bloque. Au-dessus, elle flotte et s'écarte vers le fond.
func _avancer_caisses(delta: float) -> void:
	for i in caisses.size():
		var c := caisses[i]
		c.y = maxf(0.0, eau.niveau - c.cote)
		var flotte: bool = eau.niveau > c.cote
		if flotte and not c.flotte:
			caisse_flotte.emit(i)
		c.flotte = flotte
		if flotte:
			c.z = maxf(Reglages.CAISSE_FOND, c.z - Reglages.CAISSE_DERIVE * delta)

func _caisses_dans_le_couloir() -> Array:
	var r := []
	for c in caisses:
		if Bateau.COULOIR - c.z < Reglages.CAISSE_PROFONDEUR + Reglages.COQUE_PROFONDEUR:
			var cm := roundi(c.cote * 100.0)
			r.append({"nom": c.nom, "son": "choc_bois", "x": [c.x - Reglages.CAISSE_DEMI, c.x + Reglages.CAISSE_DEMI], "z": [c.y, c.y + c.haut],
				"conseil": "Elle flotte à %d cm, puis s’écarte. Monte l’eau plus tôt." % cm, "resume": "coulé sur %s" % c.nom})
	return r
