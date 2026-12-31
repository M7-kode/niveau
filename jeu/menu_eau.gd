class_name MenuEau extends Control
## Le menu où l'eau choisit : chaque ligne est un vrai bouton, l'eau s'arrête sous celui qui a le focus.
## Sert au titre (logo et papier peint) et à la pause (par-dessus la scène).

signal choisi(id: String)
signal deplace

const LOGO := Rect2(86, 326, 884.6, 205)

var options: Array = []          # {id, texte, icone}
var lignes: Array = []           # hauteur de l'eau pour chaque choix
var en_pause := false
var phrase := ""
var titre := ""
var index := 0
var ligne := 0.0                 # hauteur d'eau dessinée
var bateau: BateauMenu
var _boutons: Array[Button] = []
var _tween: Tween

func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED

func ouvrir(choix: Array, hauteurs: Array, depart := 0, hauteur_depart := -1.0) -> void:
	for b in _boutons:
		b.queue_free()
	_boutons.clear()
	options = choix
	lignes = hauteurs
	index = depart
	ligne = lignes[depart] if hauteur_depart < 0.0 else hauteur_depart
	for i in options.size():
		var b := Dessin.bouton(self, options[i].texte, options[i].get("icone", ""))
		b.focus_entered.connect(_viser.bind(i))
		b.pressed.connect(func(): choisi.emit(options[i].id))
		_boutons.append(b)
	for i in _boutons.size():
		for c in [SIDE_LEFT, SIDE_RIGHT]:
			_boutons[i].set_focus_neighbor(c, ".")
		_boutons[i].focus_neighbor_top = _boutons[i].get_path_to(_boutons[maxi(i - 1, 0)])
		_boutons[i].focus_neighbor_bottom = _boutons[i].get_path_to(_boutons[mini(i + 1, _boutons.size() - 1)])
	_placer()
	_boutons[depart].grab_focus()
	if hauteur_depart >= 0.0:
		_verser(lignes[depart], Reglages.REPRISE)

func _viser(i: int) -> void:
	if i == index:
		return
	index = i
	_placer()
	deplace.emit()
	_verser(lignes[i], Reglages.MENU_EAU)

func _verser(y: float, duree: float) -> void:
	if _tween:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(self, "ligne", y, duree)

func _placer() -> void:
	for i in _boutons.size():
		var b := _boutons[i]
		var sec: bool = i < index
		var taille: int = Dessin.theme.tailles.choix_actif if i == index else Dessin.theme.tailles.bouton
		if en_pause:
			Dessin.habiller(b, "plein" if i == index else ("sombre" if sec else "nu"), taille,
				Dessin.ENCRE if i == index else Dessin.PAPIER)
			if i == index:
				b.position = Vector2(560, lignes[i] - 3 - b.size.y)
			elif sec:
				b.position = Vector2(560, lignes[i] - 12 - b.size.y)
			else:
				b.position = Vector2(582, lignes[i] + 3 - Dessin.titre().get_ascent(taille))
		else:
			Dessin.habiller(b, "nu", taille, Dessin.ENCRE if i <= index else Dessin.ECUME)
			var base: float = lignes[i] + (-12.0 if i == index else (-37.0 if sec else 3.0))
			b.position = Vector2(1180 if i <= index else 1190, base - Dessin.titre().get_ascent(taille))

func _process(_d: float) -> void:
	queue_redraw()

func _unhandled_input(e: InputEvent) -> void:
	if not is_visible_in_tree() or not e is InputEventMouseButton or not e.pressed or _boutons.is_empty():
		return
	if e.button_index == MOUSE_BUTTON_WHEEL_UP:
		_boutons[maxi(index - 1, 0)].grab_focus()
	elif e.button_index == MOUSE_BUTTON_WHEEL_DOWN:
		_boutons[mini(index + 1, _boutons.size() - 1)].grab_focus()

func _draw() -> void:
	var y := ligne
	if en_pause:
		draw_rect(Rect2(0, 0, 1600, 123), Dessin.ENCRE)
		draw_rect(Rect2(0, y, 1600, 900 - y), Color(Dessin.EAU, 0.90))
		Dessin.ecrire(self, Vector2(86, 83), titre, Dessin.titre(), 60, Dessin.PAPIER)
	else:
		Dessin.mur(self, Rect2(0, 0, 1600, y))
		draw_rect(Rect2(0, y, 1600, 900 - y), Dessin.EAU)
		Dessin.ecrire(self, Vector2(86, 77), phrase, Dessin.texte(), Dessin.theme.tailles.texte, Dessin.ENCRE)
		_logo(y)
	draw_rect(Rect2(0, y - 3, 1600, 6), Dessin.ECUME)
	if bateau:
		bateau.dessiner(self, Vector2(437 if en_pause else 1077, y), 132 if en_pause else 114)
	var x: float
	if en_pause:
		x = 580 + Dessin.touche(self, Vector2(580, 802), Commandes.nom("pause")) + 16
		Dessin.ecrire(self, Vector2(x, 837), "reprendre tout de suite", Dessin.texte(), 26, Dessin.ECUME)
	else:
		Dessin.touche(self, Vector2(86, 796), "haut")
		Dessin.touche(self, Vector2(152, 796), "bas")
		x = 224 + Dessin.ecrire(self, Vector2(224, 830), "monter ou baisser l’eau", Dessin.texte(), 26, Dessin.ECUME) + 36
		x += Dessin.touche(self, Vector2(x, 796), Commandes.nom("choisir")) + 20
		Dessin.ecrire(self, Vector2(x, 830), "choisir", Dessin.texte(), 26, Dessin.ECUME)

func _logo(y: float) -> void:
	var part := clampf((y - 3 - LOGO.position.y) / LOGO.size.y, 0.0, 1.0)
	if part > 0.0:
		var sec: Texture2D = Dessin.image("res://logo/niveau_000.svg")
		draw_texture_rect_region(sec, Rect2(LOGO.position, LOGO.size * Vector2(1, part)),
			Rect2(Vector2.ZERO, sec.get_size() * Vector2(1, part)), Dessin.ENCRE)
	part = clampf((y + 3 - LOGO.position.y) / LOGO.size.y, 0.0, 1.0)
	if part < 1.0:             # le fichier « 100 » contient déjà le décalage de 7,5 vers la droite
		var mouille: Texture2D = Dessin.image("res://logo/niveau_100.svg")
		draw_texture_rect_region(mouille, Rect2(LOGO.position + Vector2(0, LOGO.size.y * part), LOGO.size * Vector2(1, 1.0 - part)),
			Rect2(Vector2(0, mouille.get_height() * part), mouille.get_size() * Vector2(1, 1.0 - part)), Dessin.ROSE)

func reprendre_focus() -> void:
	_boutons[index].grab_focus()
