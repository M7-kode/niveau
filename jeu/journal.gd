class_name Journal extends RefCounted
## Une ligne par essai dans user://niveau_journal.csv, pour savoir où les joueurs coulent.
## Reste sur l'ordinateur : rien n'est envoyé. Se lit avec outils/bilan.py.

const ENTETE := "date;piece;courant;resultat;x;eau_cm;papier;duree_s"

static func noter(chemin: String, piece: String, courant: String, resultat: String, x: float, eau: float, papier: float, duree: float) -> void:
	var neuf := not FileAccess.file_exists(chemin)
	var f := FileAccess.open(chemin, FileAccess.WRITE if neuf else FileAccess.READ_WRITE)
	if f == null:
		return
	f.seek_end()
	if neuf:
		f.store_line(ENTETE)
	f.store_line("%s;%s;%s;%s;%.2f;%d;%d;%.1f" % [Time.get_datetime_string_from_system(), piece, courant, resultat,
		x, roundi(eau * 100.0), roundi(papier * 100.0), duree])
