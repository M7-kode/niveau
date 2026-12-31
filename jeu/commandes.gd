class_name Commandes extends RefCounted
## Clavier, manette et molette, réunis en actions. Dit aussi quel nom afficher sur les touches.

const MODIFIABLES := ["monter", "descendre", "pause"]
const DEFAUT := {"monter": KEY_UP, "descendre": KEY_DOWN, "pause": KEY_ESCAPE}

static var manette := false
static var touches := DEFAUT.duplicate()
static var _molette := 0.0       # sens du dernier cran
static var _molette_fin := 0

static func installer() -> void:
	_action("monter", [KEY_UP, KEY_W], [JOY_BUTTON_DPAD_UP], -1.0)
	_action("descendre", [KEY_DOWN, KEY_S], [JOY_BUTTON_DPAD_DOWN], 1.0)
	_action("pause", [KEY_ESCAPE], [JOY_BUTTON_START])
	_action("retour", [KEY_ESCAPE], [JOY_BUTTON_START, JOY_BUTTON_B])
	_action("recommencer", [KEY_R], [JOY_BUTTON_Y])
	# Godot ne relie aucun bouton de manette à « valider »
	var valider := InputEventJoypadButton.new()
	valider.button_index = JOY_BUTTON_A
	valider.device = -1
	InputMap.action_add_event("ui_accept", valider)
	# W et S déplacent aussi l'eau des menus (Z et S sur un clavier français)
	InputMap.action_add_event("ui_up", _touche(KEY_W))
	InputMap.action_add_event("ui_down", _touche(KEY_S))

static func _touche(k: Key) -> InputEventKey:
	var e := InputEventKey.new()
	e.physical_keycode = k
	return e

static func _action(nom: String, cles: Array, boutons: Array, axe := 0.0) -> void:
	if not InputMap.has_action(nom):
		InputMap.add_action(nom, 0.4)
	InputMap.action_erase_events(nom)
	for k in cles:
		InputMap.action_add_event(nom, _touche(k))
	for b in boutons:
		var j := InputEventJoypadButton.new()
		j.button_index = b
		j.device = -1
		InputMap.action_add_event(nom, j)
	if axe != 0.0:
		var m := InputEventJoypadMotion.new()
		m.axis = JOY_AXIS_LEFT_Y
		m.axis_value = axe
		m.device = -1
		InputMap.action_add_event(nom, m)

## Remplace la touche principale d'une action. Refuse une touche déjà prise par une autre.
static func modifier(action: String, cle: int) -> bool:
	if cle in [KEY_ENTER, KEY_KP_ENTER, KEY_R]:
		return false
	for a in MODIFIABLES:
		if a != action and touches[a] == cle:
			return false
	touches[action] = cle
	appliquer(touches)
	return true

static func appliquer(t: Dictionary) -> void:
	for a in MODIFIABLES:
		touches[a] = int(t.get(a, DEFAUT[a]))
	var m: Array = [touches.monter]
	var d: Array = [touches.descendre]
	if KEY_W not in touches.values():
		m.append(KEY_W)
	if KEY_S not in touches.values():
		d.append(KEY_S)
	_action("monter", m, [JOY_BUTTON_DPAD_UP], -1.0)
	_action("descendre", d, [JOY_BUTTON_DPAD_DOWN], 1.0)
	_action("pause", [touches.pause], [JOY_BUTTON_START])

static func molette(sens: float) -> void:
	_molette = sens
	_molette_fin = Time.get_ticks_msec() + int(Reglages.MOLETTE * 1000.0)

static func sens() -> float:
	var s := Input.get_axis("descendre", "monter")   # le stick dose, une touche donne tout
	if s == 0.0 and Time.get_ticks_msec() < _molette_fin:
		return _molette
	return s

## Note le dernier appareil utilisé. Renvoie vrai s'il a changé.
static func noter(e: InputEvent) -> bool:
	var avant := manette
	if e is InputEventJoypadButton or (e is InputEventJoypadMotion and absf(e.axis_value) > 0.5):
		manette = true
	elif e is InputEventKey or e is InputEventMouseButton:
		manette = false
	return avant != manette

static func nom(action: String) -> String:
	if manette:
		return {"choisir": "A", "pause": "Start", "retour": "B", "monter": "haut", "descendre": "bas"}[action]
	if action == "choisir":
		return "Entrée"
	if action == "retour":
		return "Échap"
	return nom_touche(touches[action])

static func nom_touche(k: int) -> String:
	match k:
		KEY_UP: return "haut"
		KEY_DOWN: return "bas"
		KEY_ESCAPE: return "Échap"
		KEY_SPACE: return "Espace"
	var reel := DisplayServer.keyboard_get_keycode_from_physical(k) if DisplayServer.get_name() != "headless" else k
	return OS.get_keycode_string(reel)
