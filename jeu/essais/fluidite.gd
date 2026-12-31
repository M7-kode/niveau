extends SceneTree
## Mesure le temps par image, dans une vraie fenêtre, avec des variantes :
## godot --path jeu --script res://essais/fluidite.gd -- --sauvegarde=user://fluidite.json

var jeu: Node

func _initialize() -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	jeu = load("res://jeu.tscn").instantiate()
	jeu.pause_sans_focus = false
	root.add_child(jeu)
	_mesurer()

func mesure(nom: String) -> void:
	for i in 15:
		await process_frame
	var t := Time.get_ticks_usec()
	var n := 0
	while Time.get_ticks_usec() - t < 1500000:
		await process_frame
		n += 1
	print("%-28s %5.1f images/s  (%d objets dessinés)" % [nom, n * 1e6 / (Time.get_ticks_usec() - t),
		Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)])

func _mesurer() -> void:
	await process_frame
	await mesure("titre")
	jeu._entrer("cuisine")
	await mesure("cuisine")
	jeu.interface.visible = false
	await mesure("  sans interface")
	jeu.interface.visible = true
	var soleil: Light3D = jeu.piece.find_children("*", "DirectionalLight3D", true, false)[0]
	soleil.shadow_enabled = false
	await mesure("  sans ombres")
	soleil.shadow_enabled = true
	root.msaa_3d = Viewport.MSAA_DISABLED
	await mesure("  sans lissage")
	soleil.shadow_enabled = false
	await mesure("  sans ombres ni lissage")
	soleil.shadow_enabled = true
	root.msaa_3d = Viewport.MSAA_2X
	for id in EcranMaison.PIECES:
		jeu._entrer(id)
		await mesure(id)
	quit()
