extends SceneTree
## Filme un passage de chaque pièce, avec le son, pour le site :
## godot --path jeu --windowed --resolution 1280x720 --write-movie /chemin/film.avi --fixed-fps 30 --script res://essais/film.gd -- --sauvegarde=user://film.json --dossier=/chemin

const PLANS := [["cuisine", 0.4, 5.2], ["bibliotheque", 0.7, 5.0], ["chambre", 1.2, 5.0], ["grenier", 1.4, 5.6]]

func _initialize() -> void:
	var dossier := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--dossier="):
			dossier = a.trim_prefix("--dossier=")
	_filmer(dossier)

func _filmer(dossier: String) -> void:
	await process_frame
	var jeu: Node = load("res://jeu.tscn").instantiate()
	jeu.pause_sans_focus = false
	root.add_child(jeu)
	jeu._titre()
	for i in 6:
		await process_frame
	jeu.bateau_menu.get_texture().get_image().save_png(dossier + "/bateau.png")
	jeu.sons.reveiller()
	var debut := Engine.get_process_frames()
	for p in PLANS:
		jeu._entrer(p[0])
		jeu.interface.apprendre = false
		jeu.partie.auto = true
		jeu.partie.etat = Partie.NAVIGUE
		while jeu.partie.x < p[1]:
			jeu.partie._physics_process(1.0 / 60.0)
		print("PLAN %s image %d" % [p[0], Engine.get_process_frames() - debut])
		while jeu.partie.x < p[2] and jeu.partie.etat == Partie.NAVIGUE:
			jeu._lent = 0.0          # filmer est lent : garder les ombres
			await process_frame
	print("FIN image %d" % (Engine.get_process_frames() - debut))
	for f in ["user://film.json", "user://film_journal.csv"]:
		if FileAccess.file_exists(f):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(f))
	quit()
