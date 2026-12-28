class_name Voices extends Node
## Voix des habitants : les voix françaises de Windows (synthèse vocale intégrée),
## avec une hauteur différente pour chaque personnage. Sans voix française, un babillage.

var enabled := true
var volume := 80
var fem := []
var masc := []
var any := []
var babble: Array[AudioStream] = []
var player: AudioStreamPlayer
var _babble_left := 0
var _babble_t := 0.0
var _babble_pitch := 1.0

const FEM_HINT := ["hortense", "julie", "denise", "eloise", "sylvie", "amelie", "caroline", "brigitte", "celeste", "female", "femme", "virginie", "marie"]
const MASC_HINT := ["paul", "henri", "claude", "jerome", "remy", "alain", "male", "homme", "antoine", "guillaume", "thomas"]

func _ready():
	player = AudioStreamPlayer.new(); player.bus = "Voix"; add_child(player)
	for i in 2: babble.append(load("res://assets/snd/babil_%d.ogg" % i))
	if DisplayServer.has_feature(DisplayServer.FEATURE_TEXT_TO_SPEECH):
		var vs: Array = DisplayServer.tts_get_voices()
		for v in vs:
			var lang: String = String(v.get("language", "")).to_lower()
			if not lang.begins_with("fr"): continue
			var nm: String = String(v.get("name", "")).to_lower()
			any.append(v.id)
			var is_f := false; var is_m := false
			for h in FEM_HINT:
				if nm.contains(h): is_f = true
			for h in MASC_HINT:
				if nm.contains(h): is_m = true
			if is_f: fem.append(v.id)
			elif is_m: masc.append(v.id)
	print("voix françaises : ", any.size(), " (f ", fem.size(), ", h ", masc.size(), ")")

func has_tts() -> bool:
	return any.size() > 0

func stop():
	if DisplayServer.has_feature(DisplayServer.FEATURE_TEXT_TO_SPEECH): DisplayServer.tts_stop()
	_babble_left = 0

func say(text: String, gender: String, pitch: float):
	stop()
	if not enabled: return
	var clean := text.replace("(", "").replace(")", "").replace("…", "...").replace("«", "").replace("»", "")
	if has_tts():
		var pool: Array = fem if gender == "f" else masc
		var vid: String = pool[0] if pool.size() > 0 else any[0]
		# une seule voix d'un genre : la hauteur fait la différence entre personnages
		var p := pitch
		if pool.is_empty(): p = pitch * (1.25 if gender == "f" else 0.75)
		DisplayServer.tts_speak(clean, vid, volume, clampf(p, 0.5, 1.8), 1.0 if gender == "f" else 0.95)
	else:
		_babble_left = mini(int(clean.length() / 3.0), 40)
		_babble_pitch = pitch * (1.35 if gender == "f" else 0.85)

func _process(delta: float) -> void:
	if _babble_left > 0:
		_babble_t -= delta
		if _babble_t <= 0.0:
			_babble_t = randf_range(0.075, 0.11)
			_babble_left -= 1
			player.stream = babble[randi() % babble.size()]
			player.pitch_scale = _babble_pitch * randf_range(0.9, 1.12)
			player.volume_db = linear_to_db(volume / 100.0) - 8.0
			player.play()
