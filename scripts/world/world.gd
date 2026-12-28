class_name World extends Node3D
## Le monde de la 1.5.0 en entier (16 × 18 km) : relief, mer et rivières, 74 villes et villages,
## constructions, maisons, végétation, obstacles, ciel et lumières de nuit.

var sky: SkyCycle
var terrain: TerrainLOD
var geo: StaticGeo
var rues: Rues
var ponts: Ponts
var houses: Houses
var flora: Flora
var colliders: Colliders
var grass: GrassField
var ocean: MeshInstance3D
var quality := 2
var lights := []
var light_grid := {}       # Vector2i (64 m) -> [Vector3]
var _last_light := Vector3(1e9, 0, 0)
var _last_focus := Vector3(1e9, 0, 0)
signal progress(step: String, f: float)

func _ready():
	add_to_group("monde")

func build_async() -> void:
	var t0 := Time.get_ticks_msec()
	progress.emit("Carte de Fiora…", 0.04)
	await get_tree().process_frame
	WD.load_all()
	progress.emit("Ciel et lumière…", 0.08)
	await get_tree().process_frame
	sky = SkyCycle.new(); sky.name = "Cycle"; add_child(sky)
	sky.setup(self, quality)
	sky.env.fog_density = 0.0003
	sky.env.fog_height = 60.0
	sky.env.fog_height_density = 0.0016
	progress.emit("Relief, mers et rivières…", 0.14)
	await get_tree().process_frame
	terrain = TerrainLOD.new(); terrain.name = "Relief"; add_child(terrain)
	terrain.setup(quality)
	_make_ocean()
	print("relief ", Time.get_ticks_msec() - t0, " ms"); t0 = Time.get_ticks_msec()
	progress.emit("Rues, ponts, quais et monuments…", 0.26)
	await get_tree().process_frame
	geo = StaticGeo.new(); geo.name = "Constructions"; add_child(geo)
	geo.setup(quality)
	rues = Rues.new(); rues.name = "Rues et chemins"; add_child(rues)
	rues.setup(terrain, quality)
	ponts = Ponts.new(); ponts.name = "Ponts"; add_child(ponts)
	ponts.build(geo)
	print("constructions ", Time.get_ticks_msec() - t0, " ms"); t0 = Time.get_ticks_msec()
	progress.emit("Obstacles…", 0.4)
	await get_tree().process_frame
	colliders = Colliders.new(); colliders.name = "Obstacles"; add_child(colliders)
	colliders.setup(self)
	colliders.setup_group()
	progress.emit("Les maisons des villes et des villages…", 0.5)
	await get_tree().process_frame
	houses = Houses.new(); houses.name = "Maisons"; add_child(houses)
	houses.build(quality)
	for b in houses.boxes: colliders.add_box(b[0], b[1])
	for c in houses.cyls: colliders.add_cylinder(c[0] - Vector3(0, 1.6, 0), c[1], c[2] + 1.6)
	print("maisons ", Time.get_ticks_msec() - t0, " ms"); t0 = Time.get_ticks_msec()
	progress.emit("Forêts, jardins et mobilier…", 0.72)
	await get_tree().process_frame
	flora = Flora.new(); flora.name = "Vegetation"; add_child(flora)
	flora.setup(quality, colliders)
	print("végétation ", Time.get_ticks_msec() - t0, " ms"); t0 = Time.get_ticks_msec()
	grass = GrassField.new(); grass.name = "Herbe"; add_child(grass)
	grass.setup(quality)
	# lumières de nuit (lanternes, lampadaires, portes)
	for p in WD.d.lamps: _add_light_point(Vector3(p[0], p[1], p[2]))
	for p in houses.lamps: _add_light_point(p)
	for p in flora.lamp_points: _add_light_point(p)
	for i in 14:
		var l := OmniLight3D.new()
		l.light_color = Color(1.0, 0.72, 0.42); l.omni_range = 12.0; l.omni_attenuation = 1.3
		l.shadow_enabled = false; l.visible = false
		add_child(l); lights.append(l)
	progress.emit("Prêt", 1.0)

func _add_light_point(p: Vector3):
	var k := Vector2i(floori(p.x / 64.0), floori(p.z / 64.0))
	if not light_grid.has(k): light_grid[k] = []
	light_grid[k].append(p)

func _make_ocean():
	var pm := PlaneMesh.new(); pm.size = Vector2(60000, 60000)
	ocean = MeshInstance3D.new(); ocean.name = "Mer"; ocean.mesh = pm
	var mat := ShaderMaterial.new(); mat.shader = load("res://shaders/ocean.gdshader")
	mat.set_shader_parameter("nrm_tex", load("res://assets/tex/water_nrm.png"))
	mat.set_shader_parameter("foam_tex", load("res://assets/tex/foam.png"))
	ocean.material_override = mat
	ocean.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ocean.position = Vector3(0, WD.SEA, 0)
	add_child(ocean)

func set_quality(q: int):
	quality = q
	if sky: sky.apply_quality(q)
	if terrain: terrain.set_quality(q)
	if rues: rues.set_quality(q)
	if grass: grass.set_quality(q)

## à appeler chaque image : caméra (affichage) et joueur (sol, obstacles)
func focus(cam: Vector3, who := Vector3.INF):
	var p := cam if who == Vector3.INF else who
	terrain.update_view(cam)
	terrain.update_physics(p)
	colliders.update(p)
	flora.update_center(cam)
	if grass: grass.update_center(p)
	ocean.position = Vector3(snappedf(cam.x, 64.0), WD.SEA, snappedf(cam.z, 64.0))
	RenderingServer.global_shader_parameter_set("player_pos", p)
	# lanternes allumées la nuit : les plus proches éclairent vraiment
	var night := sky.night_factor() if sky else 0.0
	if p.distance_to(_last_light) > 4.0 or night < 0.05:
		_last_light = p
		var near := []
		if night > 0.05:
			var c := Vector2i(floori(p.x / 64.0), floori(p.z / 64.0))
			for i in range(-1, 2):
				for j in range(-1, 2):
					for lp in light_grid.get(c + Vector2i(i, j), []):
						var d: float = (lp as Vector3).distance_squared_to(p)
						if d < 3600.0: near.append([d, lp])
			near.sort_custom(func(a, b): return a[0] < b[0])
		for i in lights.size():
			var l: OmniLight3D = lights[i]
			if i < near.size():
				l.visible = true; l.global_position = near[i][1] + Vector3(0, -0.2, 0)
			else:
				l.visible = false
	for l in lights:
		(l as OmniLight3D).light_energy = 2.2 * smoothstep(0.1, 0.7, night)

## le monde est-il prêt autour de ce point (végétation, sol) ?
func ready_near(p: Vector3) -> bool:
	return flora.ready_near(p)
