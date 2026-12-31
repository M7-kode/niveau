extends SceneTree
## Joue la partie entière avec de vrais événements d'entrée, du premier lancement à la fin du grenier.
## godot --headless --fixed-fps 60 --path jeu --script res://essais/parcours.gd -- --appareil=clavier|manette --sauvegarde=user://parcours.json

const CLAVIER := {"haut": KEY_UP, "bas": KEY_DOWN, "ok": KEY_ENTER, "pause": KEY_ESCAPE}
const MANETTE := {"haut": JOY_BUTTON_DPAD_UP, "bas": JOY_BUTTON_DPAD_DOWN, "ok": JOY_BUTTON_A, "pause": JOY_BUTTON_START}

var jeu: Node
var manette := false
var tenue := ""
var chemin := ""

func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		manette = manette or a == "--appareil=manette"
		if a.begins_with("--sauvegarde="):
			chemin = a.trim_prefix("--sauvegarde=")
	_menage()
	jeu = load("res://jeu.tscn").instantiate()
	jeu.pause_sans_focus = false
	root.add_child(jeu)
	_jouer()

func _menage() -> void:
	for f in [chemin, chemin.get_basename() + "_journal.csv"]:
		if FileAccess.file_exists(f):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(f))

func touche(nom: String, appui: bool) -> void:
	var e: InputEvent
	if manette:
		e = InputEventJoypadButton.new()
		e.button_index = MANETTE[nom]
	else:
		e = InputEventKey.new()
		e.physical_keycode = CLAVIER[nom]
		e.keycode = CLAVIER[nom]
	e.pressed = appui
	Input.parse_input_event(e)

func taper(nom: String) -> void:
	touche(nom, true)
	for i in 3:
		await process_frame
	touche(nom, false)
	for i in 6:
		await process_frame

func tenir(nom: String) -> void:
	if nom == tenue:
		return
	if tenue != "":
		touche(tenue, false)
	tenue = nom
	if nom != "":
		touche(nom, true)

func echouer(quoi: String) -> void:
	print("PARCOURS ÉCHEC : ", quoi, " (écran ", jeu.ecran, ")")
	await fermer(1)

func fermer(code: int) -> void:
	_menage()
	jeu.queue_free()
	for i in 5:
		OS.delay_msec(80)          # le fil audio travaille en temps réel : il doit relâcher ses sons
		await process_frame
	quit(code)

func attendre_ecran(nom: String) -> bool:
	for i in 240:
		if jeu.ecran == nom:
			return true
		await process_frame
	echouer("écran « %s » attendu" % nom)
	return false

func traverser(id: String) -> bool:
	if jeu.piece_id != id:
		echouer("pièce %s attendue, %s ouverte" % [id, jeu.piece_id])
		return false
	var p: Partie = jeu.partie
	await taper("haut")              # le premier appui lance le bateau
	var pause_faite := false
	while p.etat == Partie.NAVIGUE:
		var d := Conseil.solution(p.niveau, p.x) - p.eau.niveau
		# il lâche la touche avant le but : l'eau continue sur son élan
		d -= p.eau.vitesse * absf(p.eau.vitesse) / (2.0 * Reglages.EAU_ACCELERATION)
		var doux: bool = p.niveau.has("douceur") and absf(p.eau.vitesse) > 0.45
		tenir("" if absf(d) < 0.02 or doux else ("haut" if d > 0.0 else "bas"))
		if not pause_faite and p.x > 1.0:
			pause_faite = true
			tenir("")
			await taper("pause")
			if not await attendre_ecran("pause"):
				return false
			var x := p.x
			for i in 30:
				await process_frame
			if p.x != x:
				echouer("le bateau avance pendant la pause")
				return false
			await taper("pause")
			if not await attendre_ecran("jeu"):
				return false
		await physics_frame
	tenir("")
	if p.etat != Partie.TRAVERSEE:
		echouer("%s : coulé en x=%.2f, eau %.2f" % [id, p.x, p.eau.niveau])
		return false
	return await attendre_ecran("fin")

func _jouer() -> void:
	for i in 10:
		await process_frame
	if not await attendre_ecran("accueil"):
		return
	await taper("ok")
	if not await attendre_ecran("titre"):
		return
	await taper("bas")
	await taper("ok")
	if not await attendre_ecran("reglages"):
		return
	await taper("pause")
	if not await attendre_ecran("titre"):
		return
	await taper("ok")
	for id in EcranMaison.PIECES:
		if not await attendre_ecran("jeu"):
			return
		if not await traverser(id):
			return
		for i in 90:
			await process_frame
		await taper("ok")
	if not await attendre_ecran("maison"):
		return
	var lignes := FileAccess.get_file_as_string(chemin.get_basename() + "_journal.csv").strip_edges().split("\n")
	if lignes.size() != 5:
		echouer("journal : %d lignes" % lignes.size())
		return
	print("PARCOURS COMPLET à la ", "manette" if manette else "main (clavier)", " : ", jeu.sauvegarde.pieces.values().map(func(q): return "%d %%" % q.meilleur))
	await fermer(0)
