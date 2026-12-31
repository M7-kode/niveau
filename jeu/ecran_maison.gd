class_name EcranMaison extends Control
## La maison en coupe : on choisit une pièce. L'eau dehors monte à chaque pièce traversée.

signal choisi(piece: String)
signal ferme
signal deplace

const PIECES := ["cuisine", "bibliotheque", "chambre", "grenier"]
const NOMS := {"cuisine": "La cuisine", "bibliotheque": "La bibliothèque", "chambre": "La chambre", "grenier": "Le grenier"}
const CASES := {
	"chambre": Rect2(70, 287, 520, 237), "grenier": Rect2(606, 287, 520, 237),
	"cuisine": Rect2(70, 540, 520, 238), "bibliotheque": Rect2(606, 540, 520, 238),
}
const TEXTES := {
	"cuisine": ["Passe sous la table, puis", "entre les meubles.", "Attends, puis agis vite."],
	"bibliotheque": ["Les livres flottent. Ils freinent", "le bateau, et le papier n’aime", "pas attendre."],
	"chambre": ["Le canard nage devant toi.", "Si l’eau bouge vite,", "il te repousse."],
	"grenier": ["Les caisses bloquent.", "À leur cote, elles flottent", "et s’écartent."],
}
const VOISINS := {              # haut, bas, gauche, droite
	"cuisine": ["chambre", "", "", "bibliotheque"], "bibliotheque": ["grenier", "", "cuisine", ""],
	"chambre": ["", "cuisine", "", "grenier"], "grenier": ["", "bibliotheque", "chambre", ""],
}

var pieces: Dictionary           # progression, partagée avec la sauvegarde
var choix := "cuisine"
var _niveau := 712.0             # hauteur de l'eau dehors

func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED

static func accord(p: String, mot: String) -> String:
	return mot if p == "grenier" else mot + "e"

static func existe(p: String) -> bool:
	return FileAccess.file_exists("res://niveaux/%s.json" % p)

static func ouverte(p: String, progres: Dictionary) -> bool:
	var i := PIECES.find(p)
	return existe(p) and (i == 0 or progres.get(PIECES[i - 1], {}).get("traversee", false))

## Première pièce ouverte et pas encore traversée, sinon la dernière jouable.
static func prochaine(progres: Dictionary) -> String:
	var derniere := "cuisine"
	for p in PIECES:
		if ouverte(p, progres):
			derniere = p
			if not progres.get(p, {}).get("traversee", false):
				return p
	return derniere

func ouvrir(piece: String) -> void:
	choix = piece
	var n := PIECES.filter(func(p): return pieces.get(p, {}).get("traversee", false)).size()
	_niveau = 712.0 - 24.0 * n
	queue_redraw()

func _process(_d: float) -> void:
	queue_redraw()

func _unhandled_input(e: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	var actions := ["ui_up", "ui_down", "ui_left", "ui_right"]
	for i in 4:
		if e.is_action_pressed(actions[i]):
			_viser(VOISINS[choix][i])
			get_viewport().set_input_as_handled()
			return
	if e.is_action_pressed("ui_accept"):
		get_viewport().set_input_as_handled()
		_entrer()
	elif e.is_action_pressed("retour"):
		get_viewport().set_input_as_handled()
		ferme.emit()

func _viser(p: String) -> void:
	if p != "" and p != choix:
		choix = p
		deplace.emit()

func _entrer() -> void:
	if ouverte(choix, pieces):
		choisi.emit(choix)

func _gui_input(e: InputEvent) -> void:
	if not (e is InputEventMouseMotion or (e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT)):
		return
	for p in CASES:
		if CASES[p].has_point(e.position):
			_viser(p)
			if e is InputEventMouseButton:
				_entrer()
	if e is InputEventMouseButton and Rect2(1190, 790, 400, 70).has_point(e.position):
		ferme.emit()

func _draw() -> void:
	Dessin.mur(self, Rect2(0, 0, 1600, _niveau))
	draw_rect(Rect2(0, _niveau, 1600, 900 - _niveau), Dessin.EAU)
	draw_rect(Rect2(0, _niveau - 3, 1600, 6), Dessin.ECUME)
	Dessin.forme(self, PackedVector2Array([Vector2(44, 272), Vector2(387, 88), Vector2(809, 88), Vector2(1152, 272), Vector2(1152, 902), Vector2(44, 902)]), Dessin.ENCRE)
	draw_rect(Rect2(873, 70, 70, 130), Dessin.ENCRE)
	Dessin.forme(self, PackedVector2Array([Vector2(546, 226), Vector2(546, 171), Vector2(598, 125), Vector2(650, 171), Vector2(650, 226)]), Dessin.ROSE)
	for p in PIECES:
		_case(p)
	_fiche()

func _case(p: String) -> void:
	var r: Rect2 = CASES[p]
	var libre := ouverte(p, pieces)
	var vue := "res://images/piece_%s.png" % p
	if ResourceLoader.exists(vue):
		draw_texture_rect(Dessin.image(vue), r, false, Color.WHITE if libre else Color(0.5, 0.5, 0.55))
	var faite: bool = pieces.get(p, {}).get("traversee", false)
	var actif := p == choix
	var ic := "" if libre and not faite else ("ok" if faite else "sec")
	var f := Dessin.titre()
	var l := f.get_string_size(NOMS[p], HORIZONTAL_ALIGNMENT_LEFT, -1, 28).x + 32 + (35 if ic != "" or not libre else 0)
	var e := Rect2(r.position.x, r.end.y - 46, l, 46)
	var fond := Dessin.JAUNE if actif else (Dessin.ECUME if libre else Dessin.ENCRE)
	var encre := Dessin.ENCRE if actif or libre else Dessin.PAPIER
	draw_rect(e, fond)
	var x := e.position.x + 16
	if not libre:
		_cadenas(Vector2(x + 2, e.position.y + 11), encre)
		x += 35
	elif ic != "":
		draw_texture_rect(Dessin.icone(ic), Rect2(x, e.position.y + 11, 25, 25), false, encre)
		x += 35
	Dessin.ecrire(self, Vector2(x, e.position.y + 33), NOMS[p], f, 28, encre)
	if actif:
		draw_rect(r.grow(-4), Dessin.JAUNE, false, 8)

func _cadenas(o: Vector2, c: Color) -> void:
	draw_rect(Rect2(o + Vector2(0, 10), Vector2(18, 14)), c)
	draw_rect(Rect2(o + Vector2(4, 2), Vector2(10, 10)), c, false, 3)

func _fiche() -> void:
	var f := Dessin.texte()
	Dessin.ecrire(self, Vector2(1202, 192), NOMS[choix], Dessin.titre(), 56, Dessin.ENCRE)
	for i in TEXTES[choix].size():
		Dessin.ecrire(self, Vector2(1202, 297 + i * 34), TEXTES[choix][i], f, 26, Dessin.ENCRE)
	var libre := ouverte(choix, pieces)
	var d: Dictionary = pieces.get(choix, {})
	var t: Array = []
	if not existe(choix):
		t = ["Encore en travaux.", "On ne peut pas y entrer."]
	elif not libre:
		t = [accord(choix, "Fermé") + ". Traverse d’abord", NOMS[PIECES[PIECES.find(choix) - 1]].left(1).to_lower() + NOMS[PIECES[PIECES.find(choix) - 1]].substr(1) + "."]
	elif d.get("traversee", false):
		t = [accord(choix, "Traversé") + ".", "Meilleur papier : %d %%." % int(d.meilleur)]
	else:
		t = ["Pas encore %s." % accord(choix, "traversé")]
		if d.get("dernier", "") != "":
			var mots: String = "Dernier essai : %s." % d.dernier
			var coupe := mots.find("coulé") + 5
			t += [mots.left(coupe), mots.substr(coupe + 1)] if mots.length() > coupe + 1 else [mots]
	if libre:
		Dessin.page(self, Rect2(1206, 451, 50, 61), float(d.get("meilleur", 100)) / 100.0)
	for i in t.size():
		Dessin.ecrire(self, Vector2(1278 if libre else 1202, 455 + i * 34), t[i], f, 26, Dessin.ENCRE)
	var y := maxf(_niveau, 690) + 44
	if libre:
		var l := Dessin.touche(self, Vector2(1202, y), Commandes.nom("choisir"))
		Dessin.ecrire(self, Vector2(1218 + l, y + 35), "entrer dans la pièce", f, 26, Dessin.PAPIER)
	var l2 := Dessin.touche(self, Vector2(1202, y + 66), Commandes.nom("retour"))
	Dessin.ecrire(self, Vector2(1218 + l2, y + 101), "retour", f, 26, Dessin.PAPIER)
