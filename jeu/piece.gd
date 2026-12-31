class_name Piece extends Node3D
## Charge une pièce : décor, caméra, lampes, livres. Ne décide de rien.

const LARGEUR := 9.6
const HAUTEUR := 4.4
const VUE_LARGE := 10.75
const LUMIERE := 0.70            # ambiance ; avec le soleil, le papier reste juste sous le blanc
const COULEURS_LIVRES := ["corail", "papier", "lampe", "lilas"]

var reduit := false
var soleil := DirectionalLight3D.new()
var _decor: Node3D
var _env: Environment
var _lampes: Array[Dictionary] = []
var _livres: Array[Node3D] = []
var _rayures: Array[MeshInstance3D] = []
var _canard: Node3D
var _caisses: Array[Node3D] = []
var _ajout: Node3D
var _temps := 0.0

static func lire(id: String) -> Dictionary:
	var chemin := "res://niveaux/%s.json" % id
	if not FileAccess.file_exists(chemin):
		return {}
	return JSON.parse_string(FileAccess.get_file_as_string(chemin))

func _ready() -> void:
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_FRUSTUM
	cam.position = Vector3(LARGEUR * 0.5, 4.0, 17.0)
	cam.near = 1.0
	cam.far = 40.0
	cam.size = VUE_LARGE * 9.0 / 16.0 / 17.0
	cam.frustum_offset = Vector2(0, (HAUTEUR * 0.5 - 4.0) / 17.0)
	add_child(cam)
	_env = Environment.new()
	_env.background_mode = Environment.BG_COLOR
	_env.background_color = Dessin.ENCRE
	_env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_env.ambient_light_color = Color("F3F1F6")
	_env.ambient_light_energy = LUMIERE
	var we := WorldEnvironment.new()
	we.environment = _env
	add_child(we)
	soleil.rotation_degrees = Vector3(-34, -28, 0)
	soleil.light_color = Color("FFF5E6")
	soleil.light_energy = 0.36
	soleil.shadow_enabled = true
	soleil.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	soleil.directional_shadow_max_distance = 22.0
	soleil.directional_shadow_fade_start = 1.0   # sinon le mur du fond perd son ombre
	add_child(soleil)

func charger(niveau: Dictionary) -> void:
	for n in [_decor, _canard, _ajout] + _caisses + _livres + _rayures + _lampes.map(func(l): return l.noeud):
		if n:
			n.queue_free()
	_canard = null
	_ajout = null
	_caisses.clear()
	_livres.clear()
	_rayures.clear()
	_lampes.clear()
	_decor = load(niveau.modele).instantiate()
	add_child(_decor)
	for nom in niveau.get("cacher", []):         # remplacé par des objets qui bougent
		_decor.find_child(nom, true, false).visible = false
	if niveau.has("ajout"):
		_ajout = load(niveau.ajout).instantiate()
		add_child(_ajout)
	if niveau.get("canard", false):
		_canard = load("res://modeles/canard.glb").instantiate()
		add_child(_canard)
	for c in niveau.get("caisses", []):
		_caisses.append(_caisse(c))
	for d in niveau.get("lampes", []):
		var l := OmniLight3D.new()
		l.position = Vector3(d.pos[0], d.pos[1], d.pos[2])
		l.light_color = Color("FFC765")
		l.light_energy = d.energie
		l.omni_range = d.portee
		add_child(l)
		_lampes.append({"noeud": l, "energie": d.energie, "noyee": -1.0})
	for i in niveau.get("livres", []).size():
		var n := _livre(COULEURS_LIVRES[i % COULEURS_LIVRES.size()])
		n.rotation.y = [0.35, -0.25, 0.15, -0.4][i % 4]
		add_child(n)
		_livres.append(n)
	var sm := ShaderMaterial.new()
	sm.shader = load("res://rayures.gdshader")
	for o in niveau.obstacles:
		var m := MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = Vector2(o.x[1] - o.x[0], o.z[1] - o.z[0])
		m.mesh = q
		m.material_override = sm
		m.position = Vector3((o.x[0] + o.x[1]) * 0.5, (o.z[0] + o.z[1]) * 0.5, Bateau.COULOIR)
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(m)
		_rayures.append(m)

func _livre(couleur: String) -> Node3D:
	var n := Node3D.new()
	var teintes := {"corail": Color(Dessin.theme.alerte), "papier": Dessin.PAPIER, "lampe": Dessin.JAUNE,
		"lilas": Color(Dessin.theme.couleurs_seches.lilas_chambre)}
	for p in [[Vector3(0.48, 0.07, 0.34), teintes[couleur], 0.0], [Vector3(0.47, 0.048, 0.35), Dessin.PAPIER, 0.012]]:
		var m := MeshInstance3D.new()
		var b := BoxMesh.new()
		b.size = p[0]
		m.mesh = b
		m.position.x = p[2]
		var mat := StandardMaterial3D.new()
		mat.albedo_color = p[1]
		m.material_override = mat
		n.add_child(m)
	return n

func _caisse(c: Dictionary) -> Node3D:
	var n := Node3D.new()
	var m: Node3D = load("res://modeles/caisse.glb").instantiate()
	m.scale = Vector3(Reglages.CAISSE_DEMI * 2.0, c.haut, Reglages.CAISSE_PROFONDEUR * 2.0)
	n.add_child(m)
	var cote := Label3D.new()        # la cote peinte, comme sur l'échelle du mur
	cote.text = str(roundi(c.cote * 100.0))
	cote.font = Dessin.titre()
	cote.font_size = 96
	cote.pixel_size = 0.0028
	cote.modulate = Dessin.PAPIER
	cote.outline_modulate = Dessin.ENCRE
	cote.outline_size = 22
	cote.position = Vector3(0, c.haut * 0.5, Reglages.CAISSE_PROFONDEUR + 0.03)
	n.add_child(cote)
	add_child(n)
	return n

func montrer_objets(canard: Dictionary, caisses: Array[Dictionary], x: float, eau: float, delta: float) -> void:
	if _canard and not canard.is_empty():
		# il regarde devant lui, ou se retourne vers le bateau quand il s'énerve
		var angle := 0.0 if canard.enerve or canard.repos > 0.6 else PI
		_canard.rotation.y = lerp_angle(_canard.rotation.y, angle, 1.0 - exp(-14.0 * delta))
		_canard.rotation.z = sin(_temps * 1.9) * 0.04
		_canard.position = Vector3(canard.x, eau - 0.05 + sin(_temps * 2.3) * 0.01, Bateau.COULOIR)
	for i in mini(caisses.size(), _caisses.size()):
		var c := caisses[i]
		var n := _caisses[i]
		var bouge := sin(_temps * 1.4 + i * 2.0) if c.flotte else 0.0
		n.position = Vector3(c.x, c.y + bouge * 0.012, c.z)
		n.rotation.z = lerpf(n.rotation.z, bouge * 0.035, 1.0 - exp(-5.0 * delta))

func contraste(actif: bool) -> void:
	_env.ambient_light_energy = LUMIERE * (1.25 if actif else 1.0)
	for r in _rayures:
		r.visible = actif

func montrer_livres(livres: Array[Dictionary], delta: float) -> void:
	_temps += delta * (0.0 if reduit else 1.0)
	for i in mini(livres.size(), _livres.size()):
		var l := livres[i]
		var n := _livres[i]
		# un livre touché glisse vers le fond, hors du couloir
		var z := move_toward(n.position.z, -2.3, delta * 0.9) if l.touche else Bateau.COULOIR
		n.position = Vector3(l.x, l.y + sin(_temps * 1.6 + i * 2.0) * 0.008, z)
		n.rotation.z = sin(_temps * 1.3 + i) * 0.05

## Une lampe noyée clignote deux fois, puis s'éteint.
func eclairer(eau: float, delta: float) -> void:
	for l in _lampes:
		if eau < l.noeud.position.y:
			l.noyee = -1.0
			l.noeud.light_energy = l.energie
			continue
		l.noyee = 0.0 if l.noyee < 0.0 else l.noyee + delta
		var allumee: bool = not reduit and l.noyee < 0.5 and int(l.noyee / 0.125) % 2 == 1
		l.noeud.light_energy = l.energie if allumee else 0.0
