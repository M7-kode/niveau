class_name EcranReglages extends Control
## Les réglages : haut et bas changent de ligne, gauche et droite changent la valeur.

signal ferme
signal change

const HAUT := 197.0
const PAS := 88.0
const VITESSES := ["lente", "normale", "rapide"]
const DEMANDES := {"monter": "monter l’eau", "descendre": "baisser l’eau", "pause": "la pause"}

var valeurs: Dictionary          # partagé avec la sauvegarde
var index := 0
var attend := ""                 # action dont on attend la nouvelle touche
var refus := false
var lignes := [
	["musique", "Musique", "volume"],
	["eau", "Bruits de l’eau", "volume"],
	["courant", "Vitesse du courant", "vitesse"],
	["reduit", "Réduire les secousses et les flashs", "oui_non"],
	["haut_du_mat", "Montrer le haut du mât", "oui_non"],
	["contraste", "Contraste renforcé", "oui_non"],
	["touches", "Touches", "touches"],
]

func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED

func ouvrir() -> void:
	index = 0
	attend = ""
	refus = false
	queue_redraw()

func _process(_d: float) -> void:
	queue_redraw()

func _unhandled_input(e: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	if attend != "":
		if e is InputEventKey and e.pressed and not e.echo:
			_recevoir(e.physical_keycode)
			get_viewport().set_input_as_handled()
		return
	var traite := true
	if e.is_action_pressed("ui_up", true):
		index = maxi(index - 1, 0)
	elif e.is_action_pressed("ui_down", true):
		index = mini(index + 1, lignes.size() - 1)
	elif e.is_action_pressed("ui_left", true):
		_changer(-1)
	elif e.is_action_pressed("ui_right", true):
		_changer(1)
	elif e.is_action_pressed("ui_accept"):
		_changer(0)
	elif e.is_action_pressed("retour"):
		ferme.emit()
	else:
		traite = false
	if traite:
		get_viewport().set_input_as_handled()

func _changer(sens: int) -> void:
	var cle: String = lignes[index][0]
	match lignes[index][2]:
		"volume":
			valeurs[cle] = clampi(int(valeurs[cle]) + sens * 5, 0, 100)
		"vitesse":
			var i := VITESSES.find(valeurs.courant)
			valeurs.courant = VITESSES[(i + 1) % 3 if sens == 0 else clampi(i + sens, 0, 2)]
		"oui_non":
			valeurs[cle] = not valeurs[cle] if sens == 0 else sens > 0
		"touches":
			if sens == 0:
				attend = "monter"
				refus = false
			return
	change.emit()

func _recevoir(cle: int) -> void:
	refus = not Commandes.modifier(attend, cle)
	if refus:
		return
	var i := Commandes.MODIFIABLES.find(attend) + 1
	attend = Commandes.MODIFIABLES[i] if i < Commandes.MODIFIABLES.size() else ""
	valeurs.touches = Commandes.touches.duplicate()
	change.emit()

func _gui_input(e: InputEvent) -> void:
	if attend != "" or not e is InputEventMouse:
		return
	var i := floori((e.position.y - HAUT + 5) / PAS)
	if i >= 0 and i < lignes.size() and (e is InputEventMouseMotion or e is InputEventMouseButton):
		index = i
	var appui: bool = e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT
	var glisse: bool = e is InputEventMouseMotion and e.button_mask & MOUSE_BUTTON_MASK_LEFT
	if appui and e.position.y < 150 and e.position.x > 1160:
		ferme.emit()
	if i < 0 or i >= lignes.size() or e.position.x < 780:
		return
	match lignes[i][2]:
		"volume":
			if (appui or glisse) and e.position.x < 1260:
				valeurs[lignes[i][0]] = clampi(roundi((e.position.x - 800) / 4.3 / 5.0) * 5, 0, 100)
				change.emit()
		"vitesse":
			if appui:
				for k in 3:
					if _case_vitesse(k).has_point(Vector2(e.position.x, 26)):
						valeurs.courant = VITESSES[k]
						change.emit()
		_:
			if appui:
				_changer(0)

func _case_vitesse(k: int) -> Rect2:
	return [Rect2(800, 0, 114, 52), Rect2(914, 0, 150, 52), Rect2(1064, 0, 131, 52)][k]

func _draw() -> void:
	draw_rect(Rect2(0, 0, 1600, 900), Dessin.EAU)
	Dessin.mur(self, Rect2(0, 0, 1600, 150))
	draw_rect(Rect2(0, 147, 1600, 6), Dessin.ECUME)
	Dessin.ecrire(self, Vector2(86, 104), "Réglages", Dessin.titre(), 72, Dessin.ENCRE)
	var f := Dessin.texte()
	var t := "enregistrer et revenir"
	var x := 1514 - f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 26).x
	Dessin.ecrire(self, Vector2(x, 98), t, f, 26, Dessin.ENCRE)
	var l := Dessin.touche(self, Vector2(0, -100), Commandes.nom("retour"), true)
	Dessin.touche(self, Vector2(x - 16 - l, 64), Commandes.nom("retour"), true)
	for i in lignes.size():
		_ligne(i, HAUT + i * PAS)

func _ligne(i: int, y: float) -> void:
	var choisi := i == index
	if choisi:
		draw_rect(Rect2(86, y - 1, 1428, 78), Dessin.FOND)
	Dessin.ecrire(self, Vector2(110, y + 50), lignes[i][1], Dessin.texte(700 if choisi else 500), 32, Dessin.PAPIER)
	var v = valeurs.get(lignes[i][0])
	match lignes[i][2]:
		"volume":
			var px: float = 430.0 * float(v) / 100.0
			draw_rect(Rect2(800, y + 16, 430, 44), Dessin.EAU.darkened(0.25) if choisi else Dessin.FOND)
			draw_rect(Rect2(800, y + 16, px, 44), Dessin.ECUME if choisi else Dessin.ECUME.lerp(Dessin.EAU, 0.45))
			draw_rect(Rect2(clampf(800 + px - 9, 800, 1212), y + 8, 18, 60), Dessin.PAPIER)
			Dessin.ecrire(self, Vector2(1300, y + 49), str(int(v)), Dessin.titre(), 36, Dessin.JAUNE if choisi else Dessin.ECUME)
		"vitesse":
			for k in 3:
				var r := _case_vitesse(k)
				r.position.y = y + 12
				var actif: bool = VITESSES[k] == v
				draw_rect(r, Dessin.JAUNE if actif else (Dessin.EAU if choisi else Dessin.FOND))
				Dessin.centrer(self, r, y + 47, VITESSES[k].capitalize(), Dessin.texte(700), 26, Dessin.ENCRE if actif else Dessin.PAPIER)
		"oui_non":
			draw_rect(Rect2(800, y + 12, 104, 52), Dessin.EAU if choisi else Dessin.FOND)
			var c := Rect2(852 if v else 800, y + 12, 52, 52)
			draw_rect(c, Dessin.JAUNE if v else Color(Dessin.theme.couleurs_mouillees.papier))
			draw_texture_rect(Dessin.icone("ok" if v else "fermer"), Rect2(c.position + Vector2(11, 11), Vector2(30, 30)), false, Dessin.ENCRE)
			Dessin.ecrire(self, Vector2(924, y + 46), "Oui" if v else "Non", Dessin.texte(700), 26, Dessin.PAPIER)
		"touches":
			if attend != "":
				var t := "Touche déjà prise. Choisis-en une autre." if refus else "Appuie sur la touche pour %s." % DEMANDES[attend]
				Dessin.ecrire(self, Vector2(800, y + 47), t, Dessin.texte(700), 26, Dessin.JAUNE)
				return
			var x := 800.0
			for a in Commandes.MODIFIABLES:
				x += Dessin.touche(self, Vector2(x, y + 12), Commandes.nom_touche(Commandes.touches[a])) + 14
			x += 10
			var l := Dessin.ecrire(self, Vector2(x, y + 47), "modifier", Dessin.texte(), 26, Dessin.PAPIER)
			draw_rect(Rect2(x, y + 53, l, 2), Dessin.PAPIER)
