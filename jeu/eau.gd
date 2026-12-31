class_name Eau extends Node3D
## Niveau et vitesse de l'eau, puis son dessin : deux vitres teintées, un dessus, une ligne.

signal niveau_change(niveau: float)

const LARGEUR := 9.6
const PROFONDEUR := 3.6
const DEBORD := 0.68             # l'eau continue dans l'épaisseur des murs
const LIGNE := 0.034
const LIGNE_PLUS := 0.0134       # 2 pixels de plus quand l'eau bouge

var niveau := 0.0
var vitesse := 0.0
var affiche := 0.0               # niveau dessiné ; suit le calcul, sauf après un naufrage
var plafond_affiche := INF
var mouvement := 1.0             # 0 = ronds immobiles

var _volume: MeshInstance3D
var _surface: MeshInstance3D
var _ligne: MeshInstance3D
var _ms: ShaderMaterial

func _ready() -> void:
	var mat := ShaderMaterial.new()
	mat.shader = load("res://eau.gdshader")
	var am := ArrayMesh.new()
	for z in [0.01, -1.9]:      # deux vitres : la seconde assombrit le fond
		var q := QuadMesh.new()
		q.size = Vector2(LARGEUR + DEBORD, 1.0) if z > 0.0 else Vector2(LARGEUR, 1.0)
		q.center_offset = Vector3(LARGEUR * 0.5, 0.5, z)
		am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, q.get_mesh_arrays())
	_volume = _piece(am, mat)
	var p := PlaneMesh.new()
	p.size = Vector2(LARGEUR + DEBORD, PROFONDEUR)
	p.center_offset = Vector3(LARGEUR * 0.5, 0, -PROFONDEUR * 0.5)
	_ms = ShaderMaterial.new()
	_ms.shader = load("res://surface.gdshader")
	_surface = _piece(p, _ms)
	var b := BoxMesh.new()
	b.size = Vector3(LARGEUR + DEBORD, 1.0, 0.01)
	var ml := StandardMaterial3D.new()
	ml.albedo_color = Dessin.PAPIER
	ml.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_ligne = _piece(b, ml)
	_ligne.position = Vector3(LARGEUR * 0.5, 0, 0.02)

func _piece(m: Mesh, mat: Material) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.mesh = m
	n.material_override = mat
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(n)
	return n

func placer(valeur: float) -> void:
	niveau = valeur
	vitesse = 0.0
	affiche = valeur
	plafond_affiche = INF
	niveau_change.emit(niveau)

## Un pas de calcul. `sens` va de -1 (baisser) à 1 (monter).
func avancer(sens: float, delta: float) -> void:
	vitesse = move_toward(vitesse, sens * Reglages.EAU_VITESSE, Reglages.EAU_ACCELERATION * delta)
	var avant := niveau
	niveau = clampf(niveau + vitesse * delta, Reglages.EAU_MIN, Reglages.EAU_MAX)
	if niveau != avant:
		niveau_change.emit(niveau)

func _process(delta: float) -> void:
	if niveau > plafond_affiche:
		affiche = move_toward(affiche, plafond_affiche, Reglages.EAU_VITESSE * 2.0 * delta)
	else:
		affiche = niveau
	_volume.scale.y = maxf(affiche, 0.001)
	_surface.position.y = affiche + 0.004
	_ligne.position.y = affiche
	_ligne.scale.y = LIGNE + LIGNE_PLUS * clampf(absf(vitesse) / Reglages.EAU_VITESSE, 0.0, 1.0)

func suivre_bateau(x: float) -> void:
	_ms.set_shader_parameter("bateau", Vector2(x, -1.2))
	_ms.set_shader_parameter("mouvement", mouvement)
