class_name Rues extends Node3D
## Rues pavées des villes et chemins de campagne (tracés propres, carrefours sans raccord),
## posés sur le relief par morceaux de 64 m. Calculés par tools/mkrues.py.

var mats := []

func setup(terrain: TerrainLOD, quality: int) -> void:
	var tm: ShaderMaterial = terrain.mat
	for mode in 2:
		var m := ShaderMaterial.new(); m.shader = load("res://shaders/rue.gdshader")
		m.set_shader_parameter("mode", mode)
		for k in ["hmap", "col_map", "macro_tex", "dirt_alb", "dirt_nrm", "grass_alb"]:
			m.set_shader_parameter(k, tm.get_shader_parameter(k))
		m.set_shader_parameter("saturation", tm.get_shader_parameter("saturation"))
		mats.append(m)
	far = [110.0, 150.0, 175.0, 205.0][clampi(quality, 0, 3)]
	for m in mats:
		m.set_shader_parameter("fade_start", far)
		m.set_shader_parameter("fade_end", far + 30.0)
	var ps: PackedScene = load("res://assets/world/rues.scn")
	var root: Node3D = ps.instantiate()
	add_child(root)
	var tris := 0
	for c in root.get_children():
		var mi: MeshInstance3D = c
		mi.mesh.surface_set_material(0, mats[int(mi.get_meta("layer", 0))])
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.visibility_range_end_margin = 20.0
		mi.extra_cull_margin = 2.0
		tris += mi.mesh.surface_get_array_index_len(0) / 3
	_apply_range()
	print("rues et chemins : ", root.get_child_count(), " morceaux, ", tris, " triangles")

var far := 175.0

func set_quality(q: int) -> void:
	far = [110.0, 150.0, 175.0, 205.0][clampi(q, 0, 3)]
	for m in mats:
		m.set_shader_parameter("fade_start", far)
		m.set_shader_parameter("fade_end", far + 30.0)
	_apply_range()

func _apply_range() -> void:
	for r in get_children():
		for c in r.get_children():
			(c as MeshInstance3D).visibility_range_end = far + 35.0
