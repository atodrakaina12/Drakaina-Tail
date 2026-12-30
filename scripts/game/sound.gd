class_name Sound extends Node
## Le sifflet de la monture et les réglages de volume des bus. Les sons du monde (pas, ambiances, bruits) et la
## musique sont dans SonsMonde (scripts/game/sons_monde.gd) : de vraies prises de son libres, aucune voix synthétique.

var music: AudioStreamPlayer
var sfx: Array[AudioStreamPlayer] = []
var _music_name := ""
var menu_music := true
var game_music := true

## sifflet pour appeler sa monture : deux notes claires (« fuî-fuiiou »), un léger souffle
static func whistle_stream() -> AudioStreamWAV:
	var rate := 22050
	var notes := [[0.0, 0.22, 1750.0, 2500.0], [0.3, 0.62, 2550.0, 1950.0]]
	var n := int(rate * 0.98)
	var data := PackedByteArray(); data.resize(n * 2)
	var ph := 0.0
	var seed := 12345
	for i in n:
		var t := float(i) / rate
		var v := 0.0
		for nt in notes:
			var t0: float = nt[0]; var t1: float = nt[1]
			if t < t0 or t > t1: continue
			var u := (t - t0) / (t1 - t0)
			var f: float = lerpf(nt[2], nt[3], u * u * (3.0 - 2.0 * u)) * (1.0 + 0.012 * sin(TAU * 6.0 * t) * u)
			ph += TAU * f / rate
			var env := smoothstep(0.0, 0.03, t - t0) * (1.0 - smoothstep(t1 - t0 - 0.06, t1 - t0, t - t0))
			seed = (seed * 1103515245 + 12345) & 0x7fffffff
			var breath := (float(seed % 2000) / 1000.0 - 1.0) * 0.05
			v += (sin(ph) * 0.85 + sin(ph * 2.0) * 0.08 + breath) * env
		var s16 := int(clampf(v * 0.6, -1.0, 1.0) * 32000.0)
		data.encode_s16(i * 2, s16)
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS; w.mix_rate = rate; w.stereo = false; w.data = data
	return w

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
