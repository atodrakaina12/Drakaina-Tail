class_name Sound extends Node
## Musique (menu et jeu) et petits bruitages de l'interface et des quêtes.
## Plus de bruits de pas, de vent ni de voix synthétiques.

var music: AudioStreamPlayer
var sfx: Array[AudioStreamPlayer] = []
var _music_name := ""
var menu_music := true
var game_music := true

static func make_buses():
	for b in ["Musique", "Effets"]:
		if AudioServer.get_bus_index(b) < 0:
			AudioServer.add_bus()
			var i := AudioServer.bus_count - 1
			AudioServer.set_bus_name(i, b)
			AudioServer.set_bus_send(i, "Master")

static func set_bus_volume(bus: String, v: float):
	var i := AudioServer.get_bus_index(bus)
	if i >= 0:
		AudioServer.set_bus_volume_db(i, linear_to_db(maxf(v, 0.001)))
		AudioServer.set_bus_mute(i, v <= 0.001)

func _loop(path: String) -> AudioStream:
	var s: AudioStream = load(path)
	if s is AudioStreamOggVorbis: (s as AudioStreamOggVorbis).loop = true
	elif s is AudioStreamMP3: (s as AudioStreamMP3).loop = true
	return s

func _ready():
	music = AudioStreamPlayer.new(); music.bus = "Musique"; add_child(music)
	for k in 6:
		var a := AudioStreamPlayer.new(); a.bus = "Effets"; add_child(a); sfx.append(a)

func play_music(name_: String, vol_db := -6.0):
	var allowed := menu_music if name_ == "titre" else game_music
	if not allowed:
		_music_name = ""
		if music.playing:
			var tw0 := create_tween(); tw0.tween_property(music, "volume_db", -40.0, 1.0); tw0.tween_callback(music.stop)
		return
	if _music_name == name_ and music.playing: return
	_music_name = name_
	var tw := create_tween()
	tw.tween_property(music, "volume_db", -40.0, 1.2 if music.playing else 0.01)
	tw.tween_callback(func():
		music.stream = _loop("res://assets/music/%s.mp3" % name_)
		music.volume_db = -40.0
		music.play()
	)
	tw.tween_property(music, "volume_db", vol_db, 2.5)

func sfx_play(name_: String, vol_db := -4.0, pitch := 1.0):
	var path := "res://assets/snd/%s.ogg" % name_
	if not ResourceLoader.exists(path): return
	var s: AudioStream = load(path)
	for a in sfx:
		if not a.playing:
			a.stream = s; a.volume_db = vol_db; a.pitch_scale = pitch; a.play(); return
