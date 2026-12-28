class_name StaticGeo extends Node3D
## Constructions fixes de la 1.5.0 (rues et places, murs, ponts, quais, canaux, guildes, cathédrale,
## phares, fermes, marchés…) : 475 000 triangles en 464 morceaux, chacun avec ses matières.

var mats := {}
var root: Node3D
var glow_points := []

func _mat(alb: String, avg: Vector3, tiling: float, rough: float, contrast := 1.0, mode := 0, detail := 1.0, metal := 0.0) -> ShaderMaterial:
	var m := ShaderMaterial.new(); m.shader = load("res://shaders/geo.gdshader")
	m.set_shader_parameter("alb", load("res://assets/tex/%s_alb.png" % alb))
	m.set_shader_parameter("nrm", load("res://assets/tex/%s_nrm.png" % alb))
	m.set_shader_parameter("avg", avg); m.set_shader_parameter("tiling", tiling)
	m.set_shader_parameter("rough", rough); m.set_shader_parameter("contrast", contrast)
	m.set_shader_parameter("mode", mode); m.set_shader_parameter("detail_amount", detail)
	m.set_shader_parameter("metal", metal)
	return m

func setup(quality: int) -> void:
	mats["pave"] = _mat("cobble", Vector3(0.202, 0.174, 0.141), 1.0 / 3.2, 0.82, 1.25)
	mats["stone"] = _mat("ashlar", Vector3(0.243, 0.212, 0.167), 1.0 / 2.6, 0.86)
	mats["plaster"] = _mat("plaster", Vector3(0.83, 0.803, 0.757), 1.0 / 3.0, 0.92, 0.9)
	mats["wood"] = _mat("wood", Vector3(0.214, 0.103, 0.041), 1.0 / 1.8, 0.8)
	mats["paint"] = _mat("plaster", Vector3(0.83, 0.803, 0.757), 1.0 / 2.0, 0.7, 1.0, 0, 0.35)
	mats["metal"] = _mat("rock", Vector3(0.211, 0.2, 0.177), 0.5, 0.45, 1.0, 0, 0.2, 0.6)
	mats["roof"] = _mat("roof", Vector3(0.482, 0.45, 0.42), 1.0 / 2.4, 0.82, 1.15)
	mats["glow"] = _mat("plaster", Vector3(0.83, 0.803, 0.757), 0.5, 0.3, 1.0, 1, 0.0)
	mats["leaf"] = _mat("grass", Vector3(0.075, 0.131, 0.023), 0.6, 0.9, 1.0, 2, 0.6)
	var eau := ShaderMaterial.new(); eau.shader = load("res://shaders/eau.gdshader")
	eau.set_shader_parameter("nrm_tex", load("res://assets/tex/water_nrm.png"))
	eau.set_shader_parameter("macro_tex", load("res://assets/tex/clouds.png"))
	mats["water"] = eau
	var mul = [0.6, 0.8, 1.0, 1.3][clampi(quality, 0, 3)]
	var ps: PackedScene = load("res://assets/world/geo.scn")
	root = ps.instantiate()
	add_child(root)
	var n := 0
	for mi in root.get_children():
		var m: MeshInstance3D = mi
		var mesh: ArrayMesh = m.mesh
		for s in mesh.get_surface_count():
			var k := mesh.surface_get_name(s)
			if mats.has(k): mesh.surface_set_material(s, mats[k])
			n += mesh.surface_get_array_len(s) / 3
		var size: float = m.get_meta("size", 80.0)
		var top: float = m.get_meta("top", 10.0)
		m.visibility_range_end = clampf(420.0 + size * 3.0 + maxf(top - 15.0, 0.0) * 12.0, 500.0, 1800.0) * mul
		m.visibility_range_end_margin = 40.0
		m.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
	print("constructions fixes : ", root.get_child_count(), " morceaux, ", n, " triangles")
