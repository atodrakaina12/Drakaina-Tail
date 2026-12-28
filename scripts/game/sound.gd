class_name Sound extends Node
## Musique, ambiances (vent, oiseaux, grillons, ville, fleuve, fontaine) et bruitages.

var music: AudioStreamPlayer
var beds := {}          # nom -> AudioStreamPlayer
var river: AudioStreamPlayer3D
var river2: AudioStreamPlayer3D
var fountain: AudioStreamPlayer3D
var sfx: Array[AudioStreamPlayer] = []
var steps := {}         # sol -> [streams]
var _music_name := ""
var world: World

static func make_buses():
	for b in ["Musique", "Effets", "Ambiance", "Voix"]:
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
	for n in ["vent", "oiseaux", "nuit", "ville"]:
		var p := AudioStreamPlayer.new(); p.bus = "Ambiance"; p.stream = _loop("res://assets/snd/%s.ogg" % n)
		p.volume_db = -80.0
		add_child(p); beds[n] = p
	for k in 6:
		var a := AudioStreamPlayer.new(); a.bus = "Effets"; add_child(a); sfx.append(a)
	for kind in ["pierre", "herbe", "bois"]:
		var l := []
		for i in 4: l.append(load("res://assets/snd/pas_%s_%d.ogg" % [kind, i]))
		steps[kind] = l

func play_music(name_: String, vol_db := -6.0):
	if _music_name == name_: return
	_music_name = name_
	var tw := create_tween()
	tw.tween_property(music, "volume_db", -40.0, 1.2 if music.playing else 0.01)
	tw.tween_callback(func():
		music.stream = _loop("res://assets/music/%s.mp3" % name_)
		music.volume_db = -40.0
		music.play()
	)
	tw.tween_property(music, "volume_db", vol_db, 2.5)

func start_world(w: World):
	world = w
	for b in beds.values(): (b as AudioStreamPlayer).play()
	river = AudioStreamPlayer3D.new(); river.bus = "Ambiance"; river.stream = _loop("res://assets/snd/fleuve.ogg")
	river.unit_size = 9.0; river.max_distance = 70.0; river.volume_db = -2.0
	add_child(river); river.play()
	river2 = river.duplicate() as AudioStreamPlayer3D; add_child(river2); river2.stream = river.stream; river2.play(6.0)
	fountain = AudioStreamPlayer3D.new(); fountain.bus = "Ambiance"; fountain.stream = _loop("res://assets/snd/fontaine.ogg")
	fountain.unit_size = 4.0; fountain.max_distance = 40.0
	var pc: Vector2 = w.gen.plaza.get_center()
	add_child(fountain); fountain.global_position = Vector3(pc.x, w.gen.h(pc.x, pc.y) + 1.5, pc.y); fountain.play()

func sfx_play(name_: String, vol_db := -4.0, pitch := 1.0):
	var s: AudioStream = load("res://assets/snd/%s.ogg" % name_)
	for a in sfx:
		if not a.playing:
			a.stream = s; a.volume_db = vol_db; a.pitch_scale = pitch; a.play(); return
	sfx[0].stream = s; sfx[0].play()

func step(kind: String, vol_db := -10.0):
	var l: Array = steps.get(kind, steps["herbe"])
	sfx_play_stream(l[randi() % l.size()], vol_db, randf_range(0.9, 1.1))

func sfx_play_stream(s: AudioStream, vol_db: float, pitch: float):
	for a in sfx:
		if not a.playing:
			a.stream = s; a.volume_db = vol_db; a.pitch_scale = pitch; a.play(); return

## ambiances selon l'heure et l'endroit
func update(listener: Vector3, delta: float):
	if world == null or world.gen == null: return
	var g := world.gen
	var night := world.sky.night_factor()
	var tf := g.town_f(listener.x, listener.z)
	var alt := clampf((listener.y - 6.0) / 60.0, 0.0, 1.0)
	var pc: Vector2 = g.plaza.get_center()
	var near_plaza := 1.0 - smoothstep(30.0, 140.0, Vector2(listener.x, listener.z).distance_to(pc))
	_fade("vent", lerpf(0.35, 0.8, maxf(alt, 1.0 - tf)), delta)
	_fade("oiseaux", (1.0 - night) * lerpf(0.75, 0.35, tf), delta)
	_fade("nuit", night * lerpf(0.8, 0.45, tf), delta)
	_fade("ville", (1.0 - night * 0.8) * near_plaza * 0.55, delta)
	# le fleuve : deux sources au plus près du joueur, en amont et en aval
	for k in 2:
		var z := listener.z + (-10.0 if k == 0 else 12.0)
		var rx := Gen.river_x(z)
		var p := (river if k == 0 else river2)
		p.global_position = Vector3(rx, 0.4, z)

func _fade(n: String, target_lin: float, delta: float):
	var p: AudioStreamPlayer = beds[n]
	var cur := db_to_linear(p.volume_db)
	cur = move_toward(cur, target_lin, delta * 0.4)
	p.volume_db = linear_to_db(maxf(cur, 0.0001))
