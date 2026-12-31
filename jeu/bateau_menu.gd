class_name BateauMenu extends SubViewport
## Le bateau 3D rendu à part, pour flotter sur la ligne d'eau des menus.

const VUE := 1.3                 # mètres visibles
const FLOTTAISON := 0.10         # hauteur de la ligne d'eau sur la coque
var _pivot := Node3D.new()
var _temps := 0.0
var _etats: Array[Node3D] = []
var mouvement := 1.0

func _init() -> void:
	size = Vector2i(320, 320)
	own_world_3d = true
	transparent_bg = true
	msaa_3d = Viewport.MSAA_4X
	render_target_update_mode = SubViewport.UPDATE_WHEN_PARENT_VISIBLE

func _ready() -> void:
	add_child(_pivot)
	for i in 4:
		var n: Node3D = load("res://modeles/bateau_%d.glb" % i).instantiate()
		n.visible = i == 0
		_pivot.add_child(n)
		_etats.append(n)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = VUE
	cam.position = Vector3(0, 0.35, 5)
	var env := Environment.new()
	env.background_mode = Environment.BG_CLEAR_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("F3F1F6")
	env.ambient_light_energy = 0.86
	cam.environment = env
	add_child(cam)
	var s := DirectionalLight3D.new()
	s.rotation_degrees = Vector3(-34, -28, 0)
	s.light_energy = 0.34
	add_child(s)

func montrer(papier: float) -> void:
	for i in 4:
		_etats[i].visible = i == Bateau.etat(papier)

func _process(delta: float) -> void:
	_temps += delta * mouvement
	_pivot.rotation.z = sin(_temps * 1.7) * 0.05

## Dessine le bateau posé sur la ligne : sec au-dessus, mouillé et décalé en dessous.
func dessiner(ci: CanvasItem, centre: Vector2, largeur: float) -> void:
	var cote := largeur * VUE / 1.12
	var coupe := 0.5 + (0.35 - FLOTTAISON) / VUE    # part de l'image au-dessus de l'eau
	var px := Vector2(size)
	var g := centre - Vector2(cote * 0.5, cote * coupe)
	var t := get_texture()
	ci.draw_texture_rect_region(t, Rect2(g, Vector2(cote, cote * coupe)), Rect2(0, 0, px.x, px.y * coupe))
	ci.draw_texture_rect_region(t, Rect2(g + Vector2(cote * 0.035, cote * coupe), Vector2(cote, cote * (1.0 - coupe))),
		Rect2(0, px.y * coupe, px.x, px.y * (1.0 - coupe)), Color(0.42, 0.85, 0.70))
