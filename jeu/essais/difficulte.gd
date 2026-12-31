extends SceneTree
## Un joueur imparfait traverse chaque pièce N fois : il connaît la route, mais réagit tard et vise mal.
## godot --headless --path jeu --script res://essais/difficulte.gd -- [--piece=grenier]

const N := 200
const REACTION := [0.12, 0.45]   # retard sur chaque décision (s)
const VISEE := 0.09              # écart-type sur le niveau visé (m)
const ZONE := 0.05               # il lâche la touche à 5 cm du but

class Joueur extends Partie:
	var retards := []
	var erreurs := []
	var sens := 0.0
	func _sens() -> float:
		var cible: float = niveau.depart.eau
		var i := 0
		for e in niveau.solution:
			if x >= e[0] + retards[i] * Reglages.COURANT[courant]:
				cible = e[1] + erreurs[i]
			i += 1
		var d := cible - eau.niveau
		if absf(d) < ZONE:
			sens = 0.0
		elif sens == 0.0 and absf(d) > ZONE * 1.6 or sens != 0.0:
			sens = signf(d)
		if niveau.has("douceur") and absf(eau.vitesse) > 0.45:
			return 0.0           # petites pressions
		return sens

func _initialize() -> void:
	seed(1)
	var pieces: Array = EcranMaison.PIECES
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--piece="):
			pieces = [a.trim_prefix("--piece=")]
	for id in pieces:
		var n := Piece.lire(id)
		for c in ["lente", "normale", "rapide"]:
			var gagne := 0
			var papier := 0.0
			var causes := {}
			for k in N:
				var p := Joueur.new()
				p.eau = Eau.new()
				p.courant = c
				p.auto = true
				for e in n.solution:
					p.retards.append(randf_range(REACTION[0], REACTION[1]))
					p.erreurs.append(randfn(0.0, VISEE))
				p.papier_touche.connect(func(o): causes[o.nom] = causes.get(o.nom, 0) + 1)
				p.papier_detrempe.connect(func(): causes["détrempé"] = causes.get("détrempé", 0) + 1)
				p.preparer(n)
				while p.etat == Partie.NAVIGUE:
					p._physics_process(1.0 / 60.0)
				if p.etat == Partie.TRAVERSEE:
					gagne += 1
					papier += p.papier
				p.eau.free()
				p.free()
			print("%-13s %-8s réussite %3d %%  papier %3d %%  %s" % [id, c, gagne * 100 / N, roundi(papier * 100.0 / maxi(gagne, 1)), causes])
	quit()
