class_name World extends Node3D
## Assemble le monde : relief, fleuve, ville, nature, herbe, ciel, lumières de nuit.

var gen: Gen
var sky: SkyCycle
var town: Town
var nature: Nature
var grass: GrassField
var quality := 2
var lamp_pos := []
var lights := []
var _last_light := Vector3(1e9, 0, 0)
signal progress(step: String, f: float)

func _ready():
	add_to_group("monde")

func build_all() -> void:
	await build_async()

func build_async() -> void:
	var t0 := Time.get_ticks_msec()
	progress.emit("Relief de Fiora…", 0.05)
	await get_tree().process_frame
	gen = Gen.new()
	gen.build_heights()
	progress.emit("Plan de Magnélia…", 0.18)
	await get_tree().process_frame
	gen.layout()
	gen.build_mask()
	print("plan+sols ", Time.get_ticks_msec() - t0, " ms, maisons ", gen.houses.size()); t0 = Time.get_ticks_msec()
	progress.emit("Ciel et lumière…", 0.26)
	await get_tree().process_frame
	sky = SkyCycle.new(); sky.name = "Cycle"; add_child(sky)
	sky.setup(self, quality)
	Terrain.build(self, gen)
	Terrain.build_water(self, gen)
	progress.emit("Maisons, quais et ponts…", 0.38)
	await get_tree().process_frame
	town = Town.new()
	town.build(self, gen)
	lamp_pos = town.lamp_nodes
	print("ville ", Time.get_ticks_msec() - t0, " ms"); t0 = Time.get_ticks_msec()
	progress.emit("Forêts et jardins…", 0.7)
	await get_tree().process_frame
	nature = Nature.new()
	nature.build(self, gen)
	print("nature ", Time.get_ticks_msec() - t0, " ms")
	grass = GrassField.new(); grass.name = "Herbe"; add_child(grass)
	grass.setup(gen, quality)
	for i in 14:
		var l := OmniLight3D.new()
		l.light_color = Color(1.0, 0.72, 0.42); l.omni_range = 11.0; l.omni_attenuation = 1.3
		l.shadow_enabled = false; l.visible = false
		add_child(l); lights.append(l)
	progress.emit("Prêt", 1.0)

func set_quality(q: int):
	quality = q
	if sky: sky.apply_quality(q)
	if grass:
		for k in grass.patches.keys():
			for n in grass.patches[k]: (n as Node).queue_free()
		grass.patches.clear(); grass.last = Vector2i(999999, 999999)
		grass.setup(gen, q)

func focus(p: Vector3):
	if grass: grass.update_center(p)
	RenderingServer.global_shader_parameter_set("player_pos", p)
	# lanternes allumées la nuit : les plus proches éclairent vraiment
	var night := sky.night_factor() if sky else 0.0
	if p.distance_to(_last_light) > 4.0 or night < 0.05:
		_last_light = p
		var near := []
		if night > 0.05:
			for lp in lamp_pos:
				var d: float = (lp as Vector3).distance_squared_to(p)
				if d < 3600.0: near.append([d, lp])
			near.sort_custom(func(a, b): return a[0] < b[0])
		for i in lights.size():
			var l: OmniLight3D = lights[i]
			if i < near.size():
				l.visible = true; l.global_position = near[i][1] + Vector3(0, -0.15, 0)
			else:
				l.visible = false
	for l in lights:
		(l as OmniLight3D).light_energy = 2.4 * smoothstep(0.1, 0.7, night)
