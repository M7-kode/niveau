class_name Bateau extends Node3D
## Le bateau en papier : ses quatre états, ses collisions, son naufrage.

const COULOIR := -1.2            # profondeur du couloir du bateau
const FOND := 0.16               # hauteur du bateau posé au sol

var reduit := false              # ni éclat, ni arrêt d'image
var _etats: Array[MeshInstance3D] = []
var _temps := 0.0
var _choc := -1.0                # temps écoulé depuis le contact, -1 = à flot
var _depart_y := 0.0
var _blanc: StandardMaterial3D
var _contour: StandardMaterial3D
var _confettis: Array[Dictionary] = []

func _ready() -> void:
	_blanc = StandardMaterial3D.new()
	_blanc.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_blanc.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_blanc.albedo_color = Color(1, 1, 1, 0)
	_contour = StandardMaterial3D.new()
	_contour.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_contour.albedo_color = Dessin.ENCRE
	_contour.cull_mode = BaseMaterial3D.CULL_FRONT
	_contour.grow = true
	_contour.grow_amount = 0.025
	for i in 4:
		var n: Node3D = load("res://modeles/bateau_%d.glb" % i).instantiate()
		add_child(n)
		var m: MeshInstance3D = n.find_children("*", "MeshInstance3D", true, false)[0]
		_etats.append(m)
	for i in Reglages.CONFETTIS:
		var c := MeshInstance3D.new()
		var q := BoxMesh.new()
		q.size = Vector3(0.09, 0.06, 0.004)
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.albedo_color = Dessin.PAPIER
		c.mesh = q
		c.material_override = mat
		c.top_level = true
		c.visible = false
		add_child(c)
		_confettis.append({"noeud": c, "vitesse": Vector3.ZERO})
	montrer(0)

static func etat(papier: float) -> int:
	return clampi(int((1.0 - papier) * 4.0), 0, 3)

func montrer(e: int) -> void:
	for i in 4:
		_etats[i].visible = i == e

func contraste(actif: bool) -> void:
	for m in _etats:
		m.material_overlay = _contour if actif else null

func remettre_a_flot() -> void:
	_choc = -1.0
	rotation = Vector3.ZERO
	for m in _etats:
		m.material_override = null
	for c in _confettis:
		c.noeud.visible = false

func suivre(x: float, eau: float, vitesse_eau: float, papier: float, delta: float) -> void:
	if _choc >= 0.0:
		_couler(delta)
		return
	_temps += delta
	position = Vector3(x, eau + sin(_temps * 2.1) * 0.012, COULOIR)
	rotation.z = lerp(rotation.z, clampf(vitesse_eau * 0.10, -0.12, 0.12) + sin(_temps * 1.7) * 0.02, 1.0 - exp(-6.0 * delta))
	montrer(etat(papier))

func heurter() -> void:
	_choc = 0.0
	_depart_y = position.y
	if not reduit:
		for m in _etats:
			m.material_override = _blanc
		_blanc.albedo_color = Color.WHITE
	for i in _confettis.size():
		var a := lerpf(0.15, PI - 0.15, (i + 0.5) / _confettis.size())
		var c := _confettis[i]
		c.noeud.position = position + Vector3(0.25, 0.25, 0.2)
		c.vitesse = Vector3(cos(a) * 1.5, sin(a) * 2.1 + 0.4, 0.5 if i % 2 else 0.1)
		c.noeud.visible = not reduit

func _couler(delta: float) -> void:
	_choc += delta
	var t := _choc - (0.0 if reduit else Reglages.PAUSE_CHOC)
	if t < 0.0:
		return                   # l'image est arrêtée
	if t > Reglages.ECLAT * 0.4:
		for m in _etats:
			m.material_override = null
		montrer(3)
	var k := clampf(t / Reglages.NAUFRAGE, 0.0, 1.0)
	k = k * k * (3.0 - 2.0 * k)
	position.y = lerpf(_depart_y, FOND, k)
	rotation.z = lerpf(0.0, -0.5, k)
	rotation.y = lerpf(0.0, 0.35, k)
	for c in _confettis:
		c.vitesse.y -= 5.5 * delta
		c.noeud.position += c.vitesse * delta
		c.noeud.rotation += Vector3(7, 5, 9) * delta
		if t > 0.9:
			c.noeud.visible = false

## Renvoie l'obstacle touché, ou un dictionnaire vide.
static func collision(x: float, eau: float, obstacles: Array) -> Dictionary:
	var t := Reglages.TOLERANCE
	var boites := [
		[x - Reglages.COQUE_DEMI + t, x + Reglages.COQUE_DEMI - t, eau - Reglages.TIRANT + t, eau + Reglages.COQUE_HAUT - t],
		[x - Reglages.MAT_DEMI + t, x + Reglages.MAT_DEMI - t, eau, eau + Reglages.MAT_HAUT - t],
	]
	for o in obstacles:
		for b in boites:
			if b[1] > o.x[0] and b[0] < o.x[1] and b[3] > o.z[0] and b[2] < o.z[1]:
				return o
	return {}

static func touche_livre(x: float, eau: float, livre: Dictionary) -> bool:
	var t := Reglages.TOLERANCE
	return absf(livre.x - x) < Reglages.COQUE_DEMI + Reglages.LIVRE_DEMI - t \
		and livre.y + Reglages.LIVRE_EPAIS > eau - Reglages.TIRANT + t
