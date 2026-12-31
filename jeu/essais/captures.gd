extends SceneTree
## Photographie chaque écran, dans une vraie fenêtre :
## godot --path jeu --fixed-fps 60 --script res://essais/captures.gd -- --sauvegarde=user://captures.json --dossier=/chemin [--vues]
## Avec --vues, refait aussi les vignettes de la maison (jeu/images/piece_*.png).

var jeu: Node
var dossier := "user://"
var vues := false

func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--dossier="):
			dossier = a.trim_prefix("--dossier=") + "/"
		vues = vues or a == "--vues"
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	_derouler()

func attendre(n: int) -> void:
	for i in n:
		await process_frame

func photo(nom: String) -> void:
	print("%6d ms  %s" % [Time.get_ticks_msec(), nom])
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(dossier + nom + ".png")

func appuyer(action: String) -> void:
	var e := InputEventAction.new()
	e.action = action
	e.pressed = true
	Input.parse_input_event(e)
	await attendre(2)
	e = e.duplicate()
	e.pressed = false
	Input.parse_input_event(e)
	await attendre(12)

## Joue la pièce en suivant la solution jusqu'en x.
func jusqua(x: float) -> void:
	jeu.partie.auto = true
	if jeu.partie.etat == Partie.ATTENTE:
		jeu.partie.etat = Partie.NAVIGUE
	while jeu.partie.x < x and jeu.partie.etat == Partie.NAVIGUE:
		jeu.partie._physics_process(1.0 / 60.0)     # sans attendre l'image
	await attendre(12)

func _derouler() -> void:
	await process_frame
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://captures.json"))
	print("RENDU ", RenderingServer.get_video_adapter_name(), " ", root.size)
	jeu = load("res://jeu.tscn").instantiate()
	jeu.pause_sans_focus = false
	root.add_child(jeu)
	await attendre(20)
	if vues:
		await _vues()
	await photo("00_accueil")
	await appuyer("ui_accept")
	await photo("01_titre_debut")
	await appuyer("ui_down")
	await photo("02_titre_reglages")
	await appuyer("ui_up")
	await appuyer("ui_accept")
	await attendre(20)
	await photo("04_premiere_partie")
	jeu.interface.apprendre = false
	await jusqua(2.55)
	await photo("05_eau_basse")
	await jusqua(6.6)
	await photo("06_eau_haute")
	await appuyer("pause")
	await attendre(30)
	await photo("10_pause")
	await appuyer("ui_down")
	await photo("10_pause_2")
	await appuyer("ui_down")
	await appuyer("ui_accept")
	await appuyer("ui_down")
	await photo("11_reglages")
	await appuyer("retour")
	await appuyer("retour")
	await attendre(30)
	# trois échecs sur l'évier
	for i in 3:
		jeu._recommencer()
		await jusqua(4.0)
		jeu.partie.auto = false
		while jeu.partie.etat == Partie.NAVIGUE:
			jeu.partie._physics_process(1.0 / 60.0)
		if i == 2:
			await attendre(3)
			await photo("12a_choc")
			await attendre(14)
			await photo("12b_eclat")
		await attendre(60)
	await photo("12_coule")
	jeu._recommencer()
	await jusqua(99.0)
	await attendre(20)
	await photo("13a_eau_descend")
	await attendre(60)
	await photo("13_traversee")
	jeu._maison()
	await appuyer("ui_right")
	await photo("03_maison")
	await appuyer("ui_up")
	await photo("03_maison_fermee")
	await appuyer("ui_down")
	await appuyer("ui_accept")
	await jusqua(1.8)
	await photo("07_livres_sous_l_eau")
	await jusqua(4.6)
	await photo("07_bibliotheque")
	jeu.sauvegarde.reglages.contraste = true
	jeu._appliquer_reglages()
	await attendre(3)
	await photo("07_contraste")
	jeu.sauvegarde.reglages.contraste = false
	jeu._appliquer_reglages()
	jeu.partie.auto = false
	jeu.partie.papier = 0.95
	await jusqua(99.0)
	await attendre(90)
	await photo("13_fin_bibliotheque")
	jeu._entrer("chambre")
	await jusqua(2.4)
	await photo("08_chambre")
	jeu.partie.niveau.douceur = 1.0
	jeu.partie.niveau.solution = [[0.0, 2.6]]
	for i in 26:
		jeu.partie._physics_process(1.0 / 60.0)
	await attendre(3)
	await photo("08_canard_enerve")
	jeu._entrer("grenier")
	await jusqua(0.8)
	await photo("09_grenier")
	await jusqua(3.8)
	await photo("09_caisses_ecartees")
	await jusqua(99.0)
	await attendre(90)
	await photo("13_fin_grenier")
	jeu._maison()
	await attendre(10)
	await photo("03_maison_finie")
	jeu._titre()
	await attendre(10)
	await photo("01_titre")
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://captures.json"))
	quit()

func _vues() -> void:
	for d in [["cuisine", 0.95], ["bibliotheque", 1.42], ["chambre", 0.9], ["grenier", 0.75]]:
		var n := Piece.lire(d[0])
		if n.is_empty():
			n = {"modele": "res://modeles/%s.glb" % d[0], "obstacles": [], "nom": "", "depart": {"x": 0.9, "eau": d[1]}, "solution": []}
		jeu.piece.charger(n)
		jeu.piece.contraste(false)
		jeu.partie.preparer(n)
		jeu.partie.x = 6.6 if d[0] == "cuisine" else 4.6
		jeu.eau.placer(d[1])
		jeu._montrer("jeu")
		jeu.interface.visible = false
		jeu.eau.visible = d[1] > 0.0
		jeu.bateau.visible = d[1] > 0.0
		await attendre(12)
		await RenderingServer.frame_post_draw
		var im := root.get_texture().get_image()
		var k := minf(im.get_width() / 1600.0, im.get_height() / 900.0)
		var marge := (Vector2(im.get_size()) - Vector2(1600, 900) * k) * 0.5
		im = im.get_region(Rect2i(marge + Vector2(86, 123) * k, Vector2(1428, 654) * k))
		im.resize(1040, 476, Image.INTERPOLATE_LANCZOS)
		im.save_png("res://images/piece_%s.png" % d[0])
	jeu.eau.visible = true
	jeu.bateau.visible = true
	jeu._accueil()
	await attendre(5)
