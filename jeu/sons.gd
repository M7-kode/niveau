class_name Sons extends Node
## Tous les sons, enregistrés pour de vrai (voir CREDITS.md). Deux bus : Musique (avec un filtre) et Eau.

const CLAPOTIS := ["clapotis_1", "clapotis_2", "clapotis_3"]
const GOUTTES := ["goutte_1", "goutte_2", "goutte_3"]
const MUSIQUE_TITRE := "chopin_goutte_d_eau"
const FONDU := 1.8               # passage d'un morceau à l'autre
const SILENCE := -60.0           # dB

var muet := false                # test automatique
var _morceaux := {}              # nom -> lecteur ; chacun reprend là où il s'est arrêté
var _demande := ""
var _reveil := false
var _fond: AudioStreamPlayer      # l'eau de la maison, toujours là
var _glisse: AudioStreamPlayer    # le remous quand le niveau bouge
var _bulles: AudioStreamPlayer    # quand l'eau est haute
var _goutte := 2.0                # temps avant la prochaine goutte
var _filtre: AudioEffectLowPassFilter
var _lecteurs: Array[AudioStreamPlayer] = []

func _ready() -> void:
	for nom in ["Musique", "Eau"]:
		if AudioServer.get_bus_index(nom) < 0:
			AudioServer.add_bus()
			AudioServer.set_bus_name(AudioServer.bus_count - 1, nom)
	_filtre = AudioEffectLowPassFilter.new()
	_filtre.cutoff_hz = Reglages.FILTRE_OUVERT
	AudioServer.add_bus_effect(AudioServer.get_bus_index("Musique"), _filtre)
	_fond = _boucle("eau_fond.ogg", "Eau")
	_glisse = _boucle("eau_glisse.ogg", "Eau")
	_bulles = _boucle("eau_bulles.ogg", "Eau")
	for l in [_fond, _glisse, _bulles]:
		l.volume_db = SILENCE
	for i in 6:
		var l := AudioStreamPlayer.new()
		l.bus = "Eau"
		add_child(l)
		_lecteurs.append(l)

func _boucle(fichier: String, bus: String) -> AudioStreamPlayer:
	var s: AudioStreamOggVorbis = load("res://sons/" + fichier)
	s.loop = true
	var l := AudioStreamPlayer.new()
	l.stream = s
	l.bus = bus
	add_child(l)
	return l

func regler(musique: float, eau: float) -> void:
	for p in [["Musique", musique], ["Eau", eau]]:
		var b := AudioServer.get_bus_index(p[0])
		AudioServer.set_bus_mute(b, p[1] <= 0)
		AudioServer.set_bus_volume_db(b, linear_to_db(maxf(p[1], 1.0) / 100.0))

func jouer(nom: String, hauteur := 1.0, volume := 0.0) -> void:
	if muet:
		return
	for l in _lecteurs:
		if not l.playing:
			var ogg := "res://sons/%s.ogg" % nom
			l.stream = load(ogg if ResourceLoader.exists(ogg) else "res://sons/%s.wav" % nom)
			l.pitch_scale = hauteur
			l.volume_db = volume
			l.play()
			return

func clapoter() -> void:
	jouer(CLAPOTIS.pick_random(), randf_range(0.92, 1.08))

## Dans les menus aussi, c'est l'eau qui répond.
func goutter(volume := 0.0) -> void:
	jouer(GOUTTES.pick_random(), randf_range(0.85, 1.2), volume)

## Aucune musique avant le premier appui.
func reveiller() -> void:
	if not _reveil:
		_reveil = true
		if not muet:
			for l in [_fond, _glisse, _bulles]:
				l.play()
		var m := _demande
		_demande = ""
		musique(m)

## Passe au morceau demandé en fondu.
func musique(nom: String) -> void:
	if muet or nom == _demande:
		return
	_demande = nom
	if not _reveil or nom == "":
		return
	if not _morceaux.has(nom):
		_morceaux[nom] = _boucle("musique/%s.ogg" % nom, "Musique")
		_morceaux[nom].volume_db = SILENCE
	for m in _morceaux:
		_fondre(_morceaux[m], m == nom)

func _fondre(l: AudioStreamPlayer, entre: bool) -> void:
	if entre:
		l.stream_paused = false
		if not l.playing:
			l.play()
	if l.has_meta("fondu"):
		l.get_meta("fondu").kill()
	var t := create_tween()
	l.set_meta("fondu", t)
	t.tween_property(l, "volume_db", 0.0 if entre else SILENCE, FONDU).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT if entre else Tween.EASE_IN)
	if not entre:
		t.tween_callback(func(): l.stream_paused = true)

## L'eau s'entend partout : un fond continu, des gouttes, un remous quand elle bouge, des bulles quand elle est haute.
func suivre_eau(niveau: float, vitesse: float, en_jeu: bool, delta: float) -> void:
	if muet or not _reveil:
		return
	var haute := en_jeu and niveau > Reglages.EAU_ETOUFFE
	var lisse := 1.0 - exp(-4.0 * delta)
	_filtre.cutoff_hz = lerpf(_filtre.cutoff_hz, Reglages.FILTRE_FERME if haute else Reglages.FILTRE_OUVERT, lisse)
	var force := clampf(absf(vitesse) / Reglages.EAU_VITESSE, 0.0, 1.0) if en_jeu else 0.0
	_vers(_fond, Reglages.SON_FOND_JEU if en_jeu else Reglages.SON_FOND_MENU, lisse)
	_vers(_glisse, force * Reglages.SON_REMOUS, 1.0 - exp(-12.0 * delta))
	_vers(_bulles, Reglages.SON_BULLES if haute else 0.0, lisse)
	_glisse.pitch_scale = 0.8 + niveau * 0.08       # plus grave quand l'eau est basse
	_goutte -= delta
	if _goutte <= 0.0:
		_goutte = randf_range(Reglages.GOUTTE_MIN, Reglages.GOUTTE_MAX)
		goutter(-12.0)

func _vers(l: AudioStreamPlayer, volume: float, part: float) -> void:
	l.volume_db = linear_to_db(maxf(lerpf(db_to_linear(l.volume_db), volume, part), 0.001))
