class_name EcranFin extends Control
## Bateau coulé ou pièce traversée : une phrase, un geste utile, un choix évident.

signal choisi(id: String)
signal deplace

const LIGNE_REUSSITE := 376.0

var reussite := false
var titre := ""
var detail := ""
var papier := 1.0
var eau: Eau
var bateau: BateauMenu
var descente := 1.0              # réussite : 0 = l'eau est au plafond, 1 = en place
var _boutons: Array[Button] = []
var _index := 0

func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)

func ouvrir(est_reussite: bool, t: String, d: String, options: Array, duree := 0.0) -> void:
	reussite = est_reussite
	titre = t
	detail = d
	for b in _boutons:
		b.queue_free()
	_boutons.clear()
	_index = 0
	for i in options.size():
		var b := Dessin.bouton(self, options[i].texte, options[i].get("icone", ""))
		b.focus_entered.connect(_viser.bind(i))
		b.pressed.connect(func(): choisi.emit(options[i].id))
		_boutons.append(b)
	for i in _boutons.size():
		var avant := _boutons[i].get_path_to(_boutons[maxi(i - 1, 0)])
		var apres := _boutons[i].get_path_to(_boutons[mini(i + 1, _boutons.size() - 1)])
		_boutons[i].focus_neighbor_left = avant
		_boutons[i].focus_neighbor_top = avant
		_boutons[i].focus_neighbor_right = apres
		_boutons[i].focus_neighbor_bottom = apres
	_placer()
	_boutons[0].grab_focus()
	descente = 1.0
	if duree > 0.0:
		descente = 0.0
		create_tween().tween_property(self, "descente", 1.0, duree).set_trans(Tween.TRANS_SINE)

func _viser(i: int) -> void:
	if i != _index:
		_index = i
		_placer()
		deplace.emit()

func _placer() -> void:
	var x := 140.0 if reussite else 86.0
	for i in _boutons.size():
		var b := _boutons[i]
		Dessin.habiller(b, "plein" if i == _index else "contour", 44, Dessin.ENCRE if i == _index else Dessin.PAPIER)
		b.size.y = 72
		b.position = Vector2(x, 623 if reussite else 382)
		x += b.size.x + 22

func _process(_d: float) -> void:
	for b in _boutons:
		b.modulate.a = 1.0 if descente > 0.85 else 0.0
	queue_redraw()

func _draw() -> void:
	if reussite:
		_dessiner_reussite()
	else:
		_dessiner_echec()

func _dessiner_echec() -> void:
	var y := Interface.hauteur(eau.affiche)
	draw_rect(Rect2(0, 0, 1600, y - 3), Color(Dessin.ENCRE, 0.78))
	Dessin.ecrire(self, Vector2(86, 222), titre, Dessin.titre(), 80, Dessin.PAPIER)
	Dessin.ecrire(self, Vector2(86, 297), detail, Dessin.texte(), 32, Dessin.PAPIER)

func _dessiner_reussite() -> void:
	var haut := lerpf(123.0, LIGNE_REUSSITE, descente)
	draw_rect(Rect2(86, haut, 1428, 777 - haut), Color(Dessin.EAU, 0.92))
	draw_rect(Rect2(86, haut - 3, 1428, 6), Dessin.ECUME)
	if bateau:
		bateau.dessiner(self, Vector2(1242, haut), 138)
	if descente <= 0.85:
		return
	var taille := 80
	while Dessin.titre().get_string_size(titre, HORIZONTAL_ALIGNMENT_LEFT, -1, taille).x > 920.0:
		taille -= 2              # « La bibliothèque » est plus longue que « La cuisine »
	Dessin.ecrire(self, Vector2(140, 482), titre, Dessin.titre(), taille, Dessin.PAPIER)
	Dessin.ecrire(self, Vector2(140, 550), detail, Dessin.texte(), 32, Dessin.PAPIER)
	Dessin.page(self, Rect2(1098, 471, 88, 107), papier)
	Dessin.ecrire(self, Vector2(1220, 528), "%d %%" % roundi(papier * 100.0), Dessin.titre(), 70, Dessin.JAUNE)
	Dessin.ecrire(self, Vector2(1220, 574), "de papier sec", Dessin.texte(), 28, Dessin.PAPIER)
