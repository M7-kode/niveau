class_name Interface extends Control
## Pendant la partie : papier, niveau en cm, nom de la pièce, aide. Ne décide de rien.

signal pause_demandee

const PAUSE := Rect2(1360, 28, 154, 68)

var partie: Partie
var nom := ""
var aide := ""
var haut_du_mat := true
var apprendre := false           # première partie : montrer les deux commandes
var vu_monter := false
var vu_descendre := false
var scene_seule := false         # échec, réussite : ni pause, ni niveau
var tenu := 0.0                  # part d'appui sur « recommencer »

func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_PASS

func _process(_d: float) -> void:
	queue_redraw()

func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT and PAUSE.has_point(e.position) and not scene_seule:
		pause_demandee.emit()

static func hauteur(eau: float) -> float:
	return Dessin.theme.scene.bas - eau * Dessin.theme.scene.pixels_par_metre

func _draw() -> void:
	if partie == null or partie.niveau.is_empty():
		return
	Dessin.page(self, Rect2(90, 31, 51, 62), partie.papier)
	Dessin.ecrire(self, Vector2(86, 850), nom, Dessin.titre(), 36, Dessin.PAPIER)
	if scene_seule:
		return
	var l := Dessin.touche(self, Vector2(0, -100), Commandes.nom("pause"))
	Dessin.touche(self, Vector2(1460 - l, 36), Commandes.nom("pause"))
	draw_texture_rect(Dessin.icone("pause"), Rect2(1474, 42, 40, 40), false)
	if tenu > 0.0:
		var x := Dessin.ecrire(self, Vector2(560, 72), "Garde l’appui pour recommencer", Dessin.texte(), 26, Dessin.PAPIER)
		draw_rect(Rect2(560, 84, x * tenu, 6), Dessin.JAUNE)
	var eau := partie.eau.affiche
	var y := hauteur(eau)
	if haut_du_mat:
		# le couloir du bateau est en retrait : on ramène la hauteur du mât au plan de coupe
		var ym := hauteur_couloir(eau + Reglages.MAT_HAUT)
		if ym > 126.0:
			draw_dashed_line(Vector2(86, ym), Vector2(1514, ym), Dessin.JAUNE, 5.0, 26.0)
			draw_rect(Rect2(0, ym - 26, 84, 52), Dessin.ENCRE)
			Dessin.centrer(self, Rect2(0, 0, 86, 0), ym - 5, "haut", Dessin.texte(700), 20, Dessin.JAUNE)
			Dessin.centrer(self, Rect2(0, 0, 86, 0), ym + 18, "du mât", Dessin.texte(700), 20, Dessin.JAUNE)
	var r := Rect2(1511, clampf(y - 42, 126, 690), 89, 84)
	draw_rect(r, Dessin.ENCRE)
	draw_rect(Rect2(r.position + Vector2(3, 3), r.size - Vector2(3, 6)), Dessin.PAPIER)
	Dessin.centrer(self, r, r.position.y + 42, str(roundi(eau * 100.0)), Dessin.titre(), 40, Dessin.ENCRE)
	Dessin.centrer(self, r, r.position.y + 69, "cm", Dessin.texte(700), 20, Dessin.ENCRE)
	if aide != "":
		Dessin.ecrire(self, Vector2(560, 848), aide, Dessin.texte(), 28, Dessin.ECUME)
	if apprendre:
		if not vu_monter:
			_commande(minf(y - 118, 640), "monter", "Fait monter l’eau")
		if not vu_descendre:
			_commande(minf(y + 34, 690), "descendre", "Fait descendre l’eau")

## Le bateau navigue 1,2 m derrière la coupe : même hauteur, légèrement plus haut à l'écran.
static func hauteur_couloir(z: float) -> float:
	var recul := 17.0 / (17.0 - Bateau.COULOIR)
	return hauteur(4.0 + (z - 4.0) * recul)

func _commande(y: float, action: String, t: String) -> void:
	var f := Dessin.texte(600)
	var l := Dessin.touche(self, Vector2(0, -200), Commandes.nom(action), true, 60)
	var l_texte := f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 30).x
	draw_rect(Rect2(560, y, l + l_texte + 60, 84), Dessin.PAPIER)
	Dessin.touche(self, Vector2(572, y + 12), Commandes.nom(action), true, 60)
	Dessin.ecrire(self, Vector2(592 + l, y + 52), t, f, 30, Dessin.ENCRE)
