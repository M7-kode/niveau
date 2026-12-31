extends Node3D
## NIVEAU. Relie la partie, le décor, les écrans, le son et la sauvegarde.
## Test automatique : godot --headless --path . -- --autotest --courant=rapide [--piece=bibliotheque]

const LIGNES_TITRE := [382.0, 466.0, 550.0, 634.0]
const LIGNES_PAUSE := [236.0, 400.0, 492.0, 584.0]

var sauvegarde := Sauvegarde.new()
var piece := Piece.new()
var eau := Eau.new()
var bateau := Bateau.new()
var partie := Partie.new()
var sons := Sons.new()
var interface := Interface.new()
var titre := MenuEau.new()
var pause := MenuEau.new()
var fin := EcranFin.new()
var reglages := EcranReglages.new()
var maison := EcranMaison.new()
var bateau_menu := BateauMenu.new()

var ecran := ""                  # titre, accueil, maison, reglages, jeu, pause, fin
var piece_id := "cuisine"
var auto := false
var pause_sans_focus := true     # changer de fenêtre met en pause (sauf pour les captures)
var echecs := 0                  # à la suite, dans la même pièce
var _retour_reglages := "titre"
var _tenu := 0.0
var _attente_fin: SceneTreeTimer
var _lent := 0.0                 # temps passé sous la fluidité voulue

func _ready() -> void:
	Commandes.installer()
	var ouvrir_piece := "cuisine"
	for a in OS.get_cmdline_user_args():
		if a == "--autotest":
			auto = true
		elif a.begins_with("--courant="):
			partie.courant = a.trim_prefix("--courant=")
		elif a.begins_with("--piece="):
			ouvrir_piece = a.trim_prefix("--piece=")
		elif a.begins_with("--sauvegarde="):
			sauvegarde.chemin = a.trim_prefix("--sauvegarde=")
	if not Reglages.COURANT.has(partie.courant) or Piece.lire(ouvrir_piece).is_empty():
		push_error("Courant ou pièce inconnus.")
		get_tree().quit(2)
		return
	sauvegarde.active = not auto
	sons.muet = auto
	sauvegarde.lire()
	partie.eau = eau
	partie.auto = auto
	for n in [piece, eau, bateau, partie, sons, bateau_menu]:
		add_child(n)
	var ui := CanvasLayer.new()
	add_child(ui)
	for e in [interface, pause, fin, titre, maison, reglages]:
		e.visible = false
		ui.add_child(e)
	_brancher()
	_appliquer_reglages()
	if auto:
		_entrer(ouvrir_piece)
	elif sauvegarde.premiere_fois:
		_accueil()
	else:
		_titre()

func _brancher() -> void:
	partie.papier_touche.connect(_sur_contact)
	partie.papier_detrempe.connect(_sur_detrempe)
	partie.piece_traversee.connect(_sur_traversee)
	partie.partie_lancee.connect(sons.clapoter)
	partie.livre_touche.connect(func(_i): sons.jouer("livre"))
	partie.canard_pousse.connect(func(): sons.jouer("livre", 1.3); sons.clapoter())
	partie.caisse_flotte.connect(func(_i): sons.jouer("goutte_3"); sons.clapoter())
	interface.partie = partie
	interface.pause_demandee.connect(_pause)
	titre.bateau = bateau_menu
	pause.bateau = bateau_menu
	pause.en_pause = true
	pause.titre = "Pause"
	fin.bateau = bateau_menu
	fin.eau = eau
	reglages.valeurs = sauvegarde.reglages
	maison.pieces = sauvegarde.pieces
	for m in [titre, pause, fin, maison]:
		m.deplace.connect(sons.goutter)
	titre.choisi.connect(_choix)
	pause.choisi.connect(_choix)
	fin.choisi.connect(_choix)
	maison.choisi.connect(func(p): sons.clapoter(); _entrer(p))
	maison.ferme.connect(func(): sons.goutter(); _titre())
	reglages.change.connect(_appliquer_reglages)
	reglages.ferme.connect(_fermer_reglages)

func _appliquer_reglages() -> void:
	var r := sauvegarde.reglages
	if not auto:
		partie.courant = r.courant
		Commandes.appliquer(r.touches)
	sons.regler(r.musique, r.eau)
	bateau.reduit = r.reduit
	piece.reduit = r.reduit
	eau.mouvement = 0.0 if r.reduit else 1.0
	bateau_menu.mouvement = eau.mouvement
	interface.haut_du_mat = r.haut_du_mat
	piece.contraste(r.contraste)
	bateau.contraste(r.contraste)

# --- Écrans ---

func _montrer(nom: String) -> void:
	ecran = nom
	if nom in ["titre", "accueil", "maison"]:
		sons.musique(Sons.MUSIQUE_TITRE)
	elif nom == "jeu":
		sons.musique(partie.niveau.get("musique", Sons.MUSIQUE_TITRE))
	var scene := nom in ["jeu", "pause", "fin"]
	titre.visible = nom in ["titre", "accueil"]
	maison.visible = nom == "maison"
	reglages.visible = nom == "reglages"
	pause.visible = nom == "pause"
	fin.visible = nom == "fin"
	interface.visible = scene and nom != "pause"
	interface.scene_seule = nom == "fin"
	partie.set_physics_process(nom == "jeu")
	get_viewport().disable_3d = not scene   # rien à calculer derrière un écran plein

func _accueil() -> void:
	titre.phrase = "Réduire les secousses et les flashs ? Ça se change dans les réglages."
	titre.ouvrir([{"id": "garder", "texte": "Non, garder"}, {"id": "reduire", "texte": "Oui, réduire"}], LIGNES_TITRE.slice(0, 2))
	_montrer("accueil")

func _titre() -> void:
	var commence := not sauvegarde.pieces.is_empty()
	var p := EcranMaison.prochaine(sauvegarde.pieces)
	bateau_menu.montrer(1.0)
	var choix := [{"id": "continuer", "texte": "Continuer"}, {"id": "maison", "texte": "La maison"}] if commence else [{"id": "continuer", "texte": "Commencer"}]
	choix += [{"id": "reglages", "texte": "Réglages"}, {"id": "quitter", "texte": "Quitter"}]
	titre.phrase = "%s t’attend. Page neuve, papier sec." % EcranMaison.NOMS[p]
	titre.ouvrir(choix, LIGNES_TITRE.slice(0, choix.size()))
	_montrer("titre")

func _maison() -> void:
	maison.ouvrir(piece_id if EcranMaison.ouverte(piece_id, sauvegarde.pieces) else "cuisine")
	_montrer("maison")

func _entrer(id: String) -> void:
	if id != piece_id:
		echecs = 0
	piece_id = id
	var niveau := Piece.lire(id)
	piece.charger(niveau)
	piece.contraste(sauvegarde.reglages.contraste)
	partie.preparer(niveau)
	interface.nom = niveau.nom
	interface.aide = "" if sauvegarde.pieces.get(id, {}).get("traversee", false) else niveau.get("aide", "")
	interface.apprendre = id == "cuisine" and not sauvegarde.pieces.has("cuisine")
	interface.vu_monter = false
	interface.vu_descendre = false
	_recommencer()

func _recommencer() -> void:
	_attente_fin = null
	_tenu = 0.0
	partie.recommencer()
	bateau.remettre_a_flot()
	_montrer("jeu")

func _pause() -> void:
	if ecran != "jeu":
		return
	bateau_menu.montrer(partie.papier)
	var depart := Interface.hauteur(eau.affiche)
	pause.ouvrir([
		{"id": "reprendre", "texte": "Reprendre", "icone": "reprendre"},
		{"id": "recommencer", "texte": "Recommencer la pièce", "icone": "recommencer"},
		{"id": "reglages", "texte": "Réglages", "icone": "reglages"},
		{"id": "maison", "texte": "Retour à la maison", "icone": "maison"},
	], LIGNES_PAUSE, 0, depart)
	_montrer("pause")

## L'eau redescend au niveau du jeu, puis le bateau repart.
func _reprendre() -> void:
	ecran = "reprise"
	pause._verser(Interface.hauteur(eau.affiche), Reglages.REPRISE)
	await get_tree().create_timer(Reglages.REPRISE).timeout
	if ecran == "reprise":
		_montrer("jeu")

func _fermer_reglages() -> void:
	sauvegarde.ecrire()
	sons.goutter()
	if _retour_reglages == "pause":
		_montrer("pause")
		pause.reprendre_focus()
	else:
		_titre()

func _choix(id: String) -> void:
	if ecran == "reprise":
		return
	sons.reveiller()
	sons.clapoter()
	match id:
		"garder", "reduire":
			sauvegarde.reglages.reduit = id == "reduire"
			sauvegarde.ecrire()
			_appliquer_reglages()
			_titre()
		"continuer": _entrer(EcranMaison.prochaine(sauvegarde.pieces))
		"suivante": _entrer(EcranMaison.PIECES[EcranMaison.PIECES.find(piece_id) + 1])
		"maison": _maison()
		"reglages":
			_retour_reglages = ecran
			reglages.ouvrir()
			_montrer("reglages")
		"quitter": get_tree().quit()
		"reprendre": _reprendre()
		"recommencer": _recommencer()
		"ralentir":
			var v := EcranReglages.VITESSES
			sauvegarde.reglages.courant = v[maxi(v.find(partie.courant) - 1, 0)]
			sauvegarde.ecrire()
			_appliquer_reglages()
			_recommencer()

# --- Fin d'un essai ---

func _sur_contact(obstacle: Dictionary) -> void:
	bateau.heurter()
	sons.jouer(obstacle.get("son", "choc_bois"))
	sons.jouer("plongeon")
	_echouer(Conseil.titre(obstacle), Conseil.phrase(partie.niveau, obstacle), Conseil.resume(partie.niveau, obstacle))

func _sur_detrempe() -> void:
	bateau.heurter()
	_echouer("Le papier est détrempé.", partie.niveau.get("detrempe", "Chaque détour mouille le papier. Va au plus court."), "coulé détrempé")

func _echouer(t: String, detail: String, resume: String) -> void:
	echecs += 1
	if auto:
		_rapport(t, 1)
		return
	sons.jouer("papier")
	sauvegarde.noter_echec(piece_id, resume)
	_noter(resume)
	eau.plafond_affiche = Reglages.EAU_VUE_ECHEC
	var options := [{"id": "recommencer", "texte": "Recommencer", "icone": "recommencer"}]
	if echecs >= Reglages.ECHECS_AVANT_AIDE and partie.courant != "lente":
		options.append({"id": "ralentir", "texte": "Ralentir le courant"})
	var attente := get_tree().create_timer(Reglages.ECHEC_APRES)
	_attente_fin = attente
	await attente.timeout
	if _attente_fin == attente:          # le joueur a pu recommencer entre-temps
		fin.ouvrir(false, t, detail, options)
		_montrer("fin")

func _sur_traversee() -> void:
	var t := "%s est %s." % [partie.niveau.nom, EcranMaison.accord(piece_id, "traversé")]
	if auto:
		_rapport(t, 0)
		return
	echecs = 0
	sons.clapoter()
	sons.goutter()
	sauvegarde.noter_reussite(piece_id, partie.papier)
	_noter("réussite")
	bateau_menu.montrer(partie.papier)
	fin.papier = partie.papier
	var i := EcranMaison.PIECES.find(piece_id) + 1
	var refaire := {"id": "recommencer", "texte": "Refaire", "icone": "recommencer"}
	if i < EcranMaison.PIECES.size() and EcranMaison.existe(EcranMaison.PIECES[i]):
		var nom: String = EcranMaison.NOMS[EcranMaison.PIECES[i]]
		nom = nom.left(1).to_lower() + nom.substr(1)
		fin.ouvrir(true, t, "Une page neuve t’attend dans %s." % nom,
			[{"id": "suivante", "texte": "Entrer dans %s" % nom, "icone": "reprendre"}, refaire], Reglages.FIN_DE_PIECE)
	else:
		fin.ouvrir(true, t, "Le bateau a quitté la maison. Reviens-y, plus sec.",
			[{"id": "maison", "texte": "Retour à la maison", "icone": "maison"}, refaire], Reglages.FIN_DE_PIECE)
	_montrer("fin")

func _noter(resultat: String) -> void:
	Journal.noter(sauvegarde.chemin.get_basename() + "_journal.csv", piece_id, partie.courant, resultat,
		partie.x, eau.niveau, partie.papier, partie.duree)

func _rapport(t: String, code: int) -> void:
	var livres := partie.livres.filter(func(l): return l.touche).size()
	print("RESULTAT ", t, " | x=%.2f eau=%.2f papier=%.0f%%" % [partie.x, eau.niveau, partie.papier * 100.0],
		" livres=%d" % livres if partie.livres.size() else "")
	get_tree().quit(code)

# --- Affichage et commandes ---

func _process(delta: float) -> void:
	var en_jeu := ecran == "jeu"
	sons.suivre_eau(eau.niveau, eau.vitesse, en_jeu and partie.etat == Partie.NAVIGUE, delta)
	if not (en_jeu or ecran == "fin"):
		return
	bateau.suivre(partie.x, eau.affiche, eau.vitesse, partie.papier, delta)
	eau.suivre_bateau(partie.x)
	piece.montrer_livres(partie.livres, delta)
	piece.montrer_objets(partie.canard, partie.caisses, partie.x, eau.affiche, delta)
	piece.eclairer(eau.affiche, delta)
	if en_jeu:
		_alleger(delta)
		var s := Commandes.sens()
		interface.vu_monter = interface.vu_monter or s > 0.0
		interface.vu_descendre = interface.vu_descendre or s < 0.0
		_tenu = _tenu + delta if Input.is_action_pressed("recommencer") else 0.0
		interface.tenu = clampf(_tenu / Reglages.RECOMMENCER_TENU, 0.0, 1.0)
		if _tenu >= Reglages.RECOMMENCER_TENU:
			_recommencer()

## Si la machine peine, on retire d'abord le lissage, puis les ombres. Le calcul du jeu ne change pas.
func _alleger(delta: float) -> void:
	_lent = _lent + delta if Engine.get_frames_per_second() < Reglages.FLUIDITE_MIN else 0.0
	if _lent < Reglages.FLUIDITE_ATTENTE:
		return
	_lent = 0.0
	if get_viewport().msaa_3d != Viewport.MSAA_DISABLED:
		get_viewport().msaa_3d = Viewport.MSAA_DISABLED
	else:
		piece.soleil.shadow_enabled = false

func _input(e: InputEvent) -> void:
	Commandes.noter(e)
	if e is InputEventKey and e.pressed and not e.echo and e.physical_keycode == KEY_F11:
		var plein := DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if plein else DisplayServer.WINDOW_MODE_FULLSCREEN)
	if (e is InputEventKey or e is InputEventMouseButton or e is InputEventJoypadButton) and e.is_pressed():
		sons.reveiller()

func _unhandled_input(e: InputEvent) -> void:
	if ecran == "jeu":
		if partie.etat == Partie.COULE and e.is_action_pressed("ui_accept"):
			_recommencer()       # pas besoin d'attendre le message
		elif partie.etat != Partie.COULE and e.is_action_pressed("pause"):
			_pause()
		elif e is InputEventMouseButton and e.pressed:
			if e.button_index == MOUSE_BUTTON_WHEEL_UP:
				Commandes.molette(1.0)
			elif e.button_index == MOUSE_BUTTON_WHEEL_DOWN:
				Commandes.molette(-1.0)
	elif ecran == "pause" and (e.is_action_pressed("pause") or e.is_action_pressed("retour")):
		_reprendre()

func _notification(quoi: int) -> void:
	if quoi == NOTIFICATION_APPLICATION_FOCUS_OUT and ecran == "jeu" and pause_sans_focus and not auto and partie.etat == Partie.NAVIGUE:
		_pause()
