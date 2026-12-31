class_name Dessin extends RefCounted
## Couleurs, polices et petits éléments communs. Les valeurs viennent de theme/niveau_theme.json.

static var theme: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://theme/niveau_theme.json"))
static var ENCRE := Color(theme.encre)
static var EAU := Color(theme.eau)
static var FOND := Color(theme.fond)
static var ECUME := Color(theme.ecume)
static var PAPIER := Color(theme.couleurs_seches.papier)
static var ROSE := Color(theme.couleurs_seches.rose_cuisine)
static var JAUNE := Color(theme.couleurs_seches.jaune_lampe)
static var _polices := {}
static var _images := {}            # gardées ici : une texture libérée après _draw s'affiche en blanc

static func titre() -> Font:
	return _variation("res://polices/Anybody-variable.woff2", 800, 75)

static func texte(graisse := 500) -> Font:
	return _variation("res://polices/AtkinsonHyperlegibleNext-variable.woff2", graisse, 0)

static func _variation(chemin: String, graisse: int, largeur: int) -> Font:
	var cle := "%s%d" % [chemin, graisse]
	if not _polices.has(cle):
		var f := FontVariation.new()
		f.base_font = load(chemin)
		var ts := TextServerManager.get_primary_interface()
		var axes := {ts.name_to_tag("wght"): graisse}
		if largeur:
			axes[ts.name_to_tag("wdth")] = largeur
		f.variation_opentype = axes
		_polices[cle] = f
	return _polices[cle]

static func image(chemin: String) -> Texture2D:
	if not _images.has(chemin):
		_images[chemin] = load(chemin)
	return _images[chemin]

static func icone(nom: String) -> Texture2D:
	return image("res://icones/%s.svg" % nom)

static func boite(couleur: Color, coupe := 0, bord := Color.TRANSPARENT, trait_ := 0) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = couleur
	s.corner_detail = 1          # un seul segment : des coins coupés, pas arrondis
	s.set_corner_radius_all(coupe)
	s.border_color = bord
	s.set_border_width_all(trait_)
	return s

static func _fond_touche(c: Color) -> StyleBoxFlat:
	if not _images.has(c):
		_images[c] = boite(c, 9)
	return _images[c]

## Écrit un texte. `pos` est le point de départ de la ligne d'écriture. Renvoie la largeur.
static func ecrire(ci: CanvasItem, pos: Vector2, t: String, police: Font, taille: int, couleur: Color) -> float:
	ci.draw_string(police, pos, t, HORIZONTAL_ALIGNMENT_LEFT, -1, taille, couleur)
	return police.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, taille).x

static func centrer(ci: CanvasItem, r: Rect2, baseline: float, t: String, police: Font, taille: int, couleur: Color) -> void:
	ci.draw_string(police, Vector2(r.position.x, baseline), t, HORIZONTAL_ALIGNMENT_CENTER, r.size.x, taille, couleur)

## Une touche de 52 px de haut, coins coupés à 45°. Renvoie sa largeur.
static func touche(ci: CanvasItem, pos: Vector2, nom: String, sombre := false, cote := 52.0) -> float:
	var fond := ENCRE if sombre else PAPIER
	var encre := PAPIER if sombre else ENCRE
	var l := cote
	var f := texte(700)
	if nom not in ["haut", "bas"]:
		l = maxf(cote, f.get_string_size(nom, HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x + 24.0)
	var r := Rect2(pos, Vector2(l, cote))
	ci.draw_style_box(_fond_touche(fond), r)
	if nom in ["haut", "bas"]:
		var c := cote * 0.5
		ci.draw_texture_rect(icone(nom), Rect2(pos + Vector2(c, c) * 0.5, Vector2(c, c)), false, encre)
	else:
		centrer(ci, r, pos.y + cote * 0.5 + 8.5, nom, f, 24, encre)
	return l

static func page(ci: CanvasItem, r: Rect2, papier: float) -> void:
	ci.draw_texture_rect(image("res://images/page_%d.svg" % Bateau.etat(papier)), r, false)

## Papier peint rose des écrans sans scène : un motif tous les 90 px.
static func mur(ci: CanvasItem, r: Rect2) -> void:
	ci.draw_rect(r, ROSE)
	ci.draw_texture_rect_region(image("res://images/mur_cuisine.png"), r, Rect2(r.position * MUR, r.size * MUR))

const MUR := 1.42                # pixels de texture par pixel d'écran

## Polygone plein aux bords lissés.
static func forme(ci: CanvasItem, points: PackedVector2Array, couleur: Color) -> void:
	ci.draw_colored_polygon(points, couleur)
	var tour := points.duplicate()
	tour.append(points[0])
	ci.draw_polyline(tour, couleur, 1.5, true)

## Habille un vrai bouton Godot. genre : "nu", "plein", "contour" ou "sombre".
static func habiller(b: Button, genre: String, taille: int, couleur: Color) -> void:
	var s: StyleBox
	match genre:
		"plein": s = boite(JAUNE)
		"contour": s = boite(Color.TRANSPARENT, 0, PAPIER, 4)
		"sombre": s = boite(ENCRE)
		_: s = StyleBoxEmpty.new()
	if genre != "nu":
		s.content_margin_left = 26
		s.content_margin_right = 30
		s.content_margin_top = 8
		s.content_margin_bottom = 8
	for e in ["normal", "hover", "pressed", "hover_pressed"]:
		b.add_theme_stylebox_override(e, s)
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	for e in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color",
			"icon_normal_color", "icon_hover_color", "icon_pressed_color", "icon_focus_color", "icon_hover_pressed_color"]:
		b.add_theme_color_override(e, couleur)
	b.add_theme_font_override("font", titre())
	b.add_theme_font_size_override("font_size", taille)
	b.add_theme_constant_override("icon_max_width", 34)
	b.add_theme_constant_override("h_separation", 22)
	b.reset_size()

static func bouton(parent: Control, t: String, ic := "") -> Button:
	var b := Button.new()
	b.text = t
	b.accessibility_name = t
	if ic != "":
		b.icon = icone(ic)
	parent.add_child(b)
	b.mouse_entered.connect(b.grab_focus)
	return b
