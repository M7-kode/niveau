extends SceneTree
## Mesure ce qui sort des haut-parleurs (crêtes en dB) : godot --path jeu --windowed --script res://essais/ecoute.gd -- --sauvegarde=user://ecoute.json

var jeu: Node

func _initialize() -> void:
	jeu = load("res://jeu.tscn").instantiate()
	jeu.pause_sans_focus = false
	root.add_child(jeu)
	_ecouter()

func mesure(nom: String, duree: float) -> void:
	var m := {"Musique": -99.0, "Eau": -99.0, "Master": -99.0}
	var fin := Time.get_ticks_msec() + int(duree * 1000)
	while Time.get_ticks_msec() < fin:
		await process_frame
		for b in m:
			m[b] = maxf(m[b], AudioServer.get_bus_peak_volume_left_db(AudioServer.get_bus_index(b), 0))
	print("%-26s musique %4.0f  eau %4.0f  total %4.0f dB" % [nom, m.Musique, m.Eau, m.Master])

func _ecouter() -> void:
	await process_frame
	await mesure("avant le premier appui", 0.7)
	jeu.sons.reveiller()
	await create_timer(2.0).timeout
	await mesure("titre", 4.0)
	jeu._entrer("cuisine")
	await create_timer(2.0).timeout
	await mesure("cuisine, eau immobile", 3.0)
	Input.action_press("monter")
	await mesure("cuisine, eau qui monte", 1.2)
	Input.action_release("monter")
	await mesure("contact et naufrage", 3.5)
	print("fluidité : ", Engine.get_frames_per_second())
	quit()
