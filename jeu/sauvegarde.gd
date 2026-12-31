class_name Sauvegarde extends RefCounted
## Pièces, meilleur papier et réglages dans un fichier JSON numéroté.

const VERSION := 1
const REGLAGES := {
	"musique": 70, "eau": 85, "courant": "normale", "reduit": false, "haut_du_mat": true,
	"contraste": false, "touches": {},
}

var chemin := "user://niveau.json"
var active := true               # faux pendant le test automatique : rien n'est écrit
var premiere_fois := true
var reglages := REGLAGES.duplicate(true)
var pieces := {}                 # id -> {traversee, meilleur, essais, dernier}

func lire() -> void:
	if not active or not FileAccess.file_exists(chemin):
		return
	var brut := FileAccess.get_file_as_string(chemin)
	var json := JSON.new()
	if json.parse(brut) != OK or not json.data is Dictionary or int(json.data.get("version", 0)) > VERSION \
			or not json.data.get("pieces") is Dictionary or not json.data.get("reglages") is Dictionary:
		# illisible ou plus récent que ce jeu : on garde une copie et on repart à neuf
		DirAccess.copy_absolute(ProjectSettings.globalize_path(chemin), ProjectSettings.globalize_path(chemin + ".copie"))
		return
	var d: Dictionary = json.data
	premiere_fois = false
	for p in d.pieces:
		if d.pieces[p] is Dictionary:
			pieces[p] = d.pieces[p]
	for cle in REGLAGES:
		var v = d.reglages.get(cle)
		if typeof(v) == typeof(REGLAGES[cle]) or (v is float and REGLAGES[cle] is int):
			reglages[cle] = v
	if not Reglages.COURANT.has(reglages.courant):
		reglages.courant = REGLAGES.courant

func ecrire() -> void:
	premiere_fois = false
	if not active:
		return
	# on écrit à côté puis on remplace : une coupure de courant n'abîme pas la partie
	var f := FileAccess.open(chemin + ".tmp", FileAccess.WRITE)
	if f == null:
		push_warning("Sauvegarde impossible : %s" % error_string(FileAccess.get_open_error()))
		return
	f.store_string(JSON.stringify({"version": VERSION, "pieces": pieces, "reglages": reglages}, "\t"))
	f.close()
	DirAccess.rename_absolute(ProjectSettings.globalize_path(chemin + ".tmp"), ProjectSettings.globalize_path(chemin))

func _piece(id: String) -> Dictionary:
	if not pieces.has(id):
		pieces[id] = {"traversee": false, "meilleur": 0, "essais": 0, "dernier": ""}
	return pieces[id]

func noter_echec(id: String, resume: String) -> void:
	var p := _piece(id)
	p.essais = int(p.get("essais", 0)) + 1
	p.dernier = resume
	ecrire()

func noter_reussite(id: String, papier: float) -> void:
	var p := _piece(id)
	p.essais = int(p.get("essais", 0)) + 1
	p.traversee = true
	p.meilleur = maxi(int(p.get("meilleur", 0)), roundi(papier * 100.0))
	ecrire()
