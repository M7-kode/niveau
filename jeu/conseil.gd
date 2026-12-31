class_name Conseil extends RefCounted
## Phrases d'échec, calculées depuis le fichier de niveau.

## Niveau d'eau que suit la solution quand le bateau est en x.
static func solution(niveau: Dictionary, x: float) -> float:
	var cible: float = niveau.depart.eau
	for etape in niveau.solution:
		if x >= etape[0]:
			cible = etape[1]
	return cible

static func _milieu(o: Dictionary) -> float:
	return (o.x[0] + o.x[1]) * 0.5

static func par_dessus(niveau: Dictionary, o: Dictionary) -> bool:
	return solution(niveau, _milieu(o)) > (o.z[0] + o.z[1]) * 0.5

## Niveaux d'eau possibles à la hauteur de l'obstacle : [minimum, maximum].
static func passage(niveau: Dictionary, obstacle: Dictionary) -> Array:
	var bas := Reglages.EAU_MIN
	var haut := Reglages.EAU_MAX
	for o in niveau.obstacles:
		if o.x[1] <= obstacle.x[0] or o.x[0] >= obstacle.x[1]:
			continue
		if par_dessus(niveau, o):
			bas = maxf(bas, o.z[1] + Reglages.TIRANT - Reglages.TOLERANCE)
		else:
			haut = minf(haut, o.z[0] - Reglages.MAT_HAUT + Reglages.TOLERANCE)
	return [bas, haut]

## Niveau conseillé en cm, arrondi à la dizaine du bon côté (à 5 cm si le passage est étroit).
static func niveau_utile(niveau: Dictionary, o: Dictionary) -> int:
	var p := passage(niveau, o)
	for pas in [10, 5, 1]:
		var n: int
		if par_dessus(niveau, o):
			n = ceili(p[0] * 100.0 / pas - 0.001) * pas
		else:
			n = floori(p[1] * 100.0 / pas + 0.001) * pas
		if n >= p[0] * 100.0 - 0.1 and n <= p[1] * 100.0 + 0.1:
			return n
	return roundi((p[0] + p[1]) * 50.0)

static func _precedent(niveau: Dictionary, obstacle: Dictionary) -> Dictionary:
	var trouve := {}
	for o in niveau.obstacles:
		if o.x[1] <= obstacle.x[0] and (trouve.is_empty() or o.x[1] > trouve.x[1]):
			trouve = o
	return trouve

static func majuscule(t: String) -> String:
	return t.left(1).to_upper() + t.substr(1)

static func titre(o: Dictionary) -> String:
	return "Le papier a touché %s." % o.nom

static func phrase(niveau: Dictionary, o: Dictionary) -> String:
	if o.has("conseil"):
		return o.conseil
	var n := niveau_utile(niveau, o)
	var dessus := par_dessus(niveau, o)
	var bord: float = o.z[1] if dessus else o.z[0]
	for q in niveau.obstacles:       # un même meuble peut être fait de plusieurs boîtes
		if q.nom == o.nom and par_dessus(niveau, q) == dessus and q.x[1] > o.x[0] and q.x[0] < o.x[1]:
			bord = maxf(bord, q.z[1]) if dessus else minf(bord, q.z[0])
	var hauteur := roundi(bord * 100.0)
	var avant := _precedent(niveau, o)
	var quand := "dès le départ"
	var eau_avant: float = niveau.depart.eau
	if not avant.is_empty():
		quand = "dès que tu %s" % avant.get("sortie", "passes " + avant.nom)
		eau_avant = solution(niveau, _milieu(avant))
	var geste: String
	if dessus:
		geste = "Monte l’eau à %d cm %s." % [n, quand] if eau_avant * 100.0 < n else "Garde l’eau au-dessus de %d cm." % n
	else:
		geste = "Baisse l’eau à %d cm %s." % [n, quand] if eau_avant * 100.0 > n else "Garde l’eau sous %d cm." % n
	return "%s est à %d cm. %s" % [majuscule(o.nom), hauteur, geste]

## Pour l'écran de la maison : « coulé sous le lustre ».
static func resume(niveau: Dictionary, o: Dictionary) -> String:
	if o.has("resume"):
		return o.resume
	return "coulé %s %s" % ["sur" if par_dessus(niveau, o) else "sous", o.nom]
