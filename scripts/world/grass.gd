class_name GrassField extends Node3D
## Herbe dense autour du joueur, seulement sur les prés (pas sur les rues, le sable, la roche ou la neige),
## teintée par la couleur du sol de la 1.5.0 ; carrés de 10 m créés et retirés au fil des déplacements.

const PATCH := 10.0
var radius := 46.0
var density := 1.9        # touffes par m²
var mat: ShaderMaterial
var fmat: ShaderMaterial
var clump: ArrayMesh
var flower: ArrayMesh
var patches := {}         # Vector2i -> [MultiMeshInstance3D, …]
var last := Vector2i(999999, 999999)
var quality := 2

func setup(q: int):
	quality = q
	density = [0.6, 1.1, 1.8, 2.5][q]
	radius = [26.0, 34.0, 44.0, 58.0][q]
	mat = ShaderMaterial.new(); mat.shader = load("res://shaders/grass.gdshader")
	mat.set_shader_parameter("macro_tex", load("res://assets/tex/clouds.png"))
	mat.set_shader_parameter("col_map", load("res://assets/world/sol_couleur.png"))
	mat.set_shader_parameter("fade_start", radius * 0.6)
	mat.set_shader_parameter("fade_end", radius - 2.0)
	fmat = mat.duplicate()
	fmat.set_shader_parameter("base_col", Color(0.2, 0.3, 0.1))
	fmat.set_shader_parameter("tip_col", Color(1, 1, 1))
	fmat.set_shader_parameter("dry_col", Color(1, 1, 1))
	fmat.set_shader_parameter("ref_col", Vector3(1, 1, 1))
	clump = _make_clump(false)
	flower = _make_clump(true)

func set_quality(q: int):
	for k in patches.keys():
		for n in patches[k]: (n as Node).queue_free()
	patches.clear(); last = Vector2i(999999, 999999)
	setup(q)

func _make_clump(flowers: bool) -> ArrayMesh:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var r := RandomNumberGenerator.new(); r.seed = 3 if flowers else 2
	var n := 4 if flowers else 11
	for b in n:
		var a := r.randf() * TAU
		var off := Vector3(cos(a), 0, sin(a)) * r.randf_range(0.0, 0.32)
		var dir := r.randf() * TAU
		var side := Vector3(cos(dir), 0, sin(dir))
		var lean := Vector3(-sin(dir), 0, cos(dir)) * r.randf_range(0.05, 0.25)
		var hgt := r.randf_range(0.26, 0.56)
		var wid := r.randf_range(0.035, 0.06)
		var tint := (Color(0.42, 0.62, 0.24) if flowers else Color(1, 1, 1)) * r.randf_range(0.8, 1.15)
		var segs := 3
		var prev_l := Vector3.ZERO; var prev_r := Vector3.ZERO
		for s in segs + 1:
			var t := float(s) / segs
			var c := off + Vector3(0, hgt * t, 0) + lean * t * t * hgt
			var w := wid * (1.0 - t * 0.9)
			var l := c - side * w; var rr := c + side * w
			if s > 0:
				var t0 := float(s - 1) / segs
				var nrm := side.cross(Vector3.UP).normalized()
				for v in [[prev_l, t0], [rr, t], [prev_r, t0], [prev_l, t0], [l, t], [rr, t]]:
					st.set_color(tint); st.set_normal(nrm); st.set_uv(Vector2(0, v[1])); st.add_vertex(v[0])
			prev_l = l; prev_r = rr
		if flowers:
			var top := off + Vector3(0, hgt, 0) + lean * hgt
			var fc: Color = [Color(1.0, 0.85, 0.1), Color(0.95, 0.95, 1.0), Color(0.8, 0.2, 0.7), Color(0.95, 0.15, 0.12), Color(0.35, 0.45, 1.0)][r.randi() % 5]
			for k in 3:
				var aa := k * TAU / 3.0
				var X := Vector3(cos(aa), 0, sin(aa)) * 0.045; var Z := Vector3(-sin(aa), 0, cos(aa)) * 0.045
				for v in [top - X - Z, top + X + Z, top + X - Z, top - X - Z, top - X + Z, top + X + Z]:
					st.set_color(fc); st.set_normal(Vector3.UP); st.set_uv(Vector2(0, 1.0)); st.add_vertex(v + Vector3(0, 0.01 * k, 0))
	return st.commit()

func update_center(p: Vector3):
	var key := Vector2i(floori(p.x / PATCH), floori(p.z / PATCH))
	if key == last: return
	last = key
	var need := {}
	var rp := int(ceil(radius / PATCH))
	for j in range(-rp, rp + 1):
		for i in range(-rp, rp + 1):
			var k := key + Vector2i(i, j)
			var cc := (Vector2(k) + Vector2(0.5, 0.5)) * PATCH
			if cc.distance_to(Vector2(p.x, p.z)) < radius + PATCH * 0.7: need[k] = true
	for k in patches.keys():
		if not need.has(k):
			for n in patches[k]: (n as Node).queue_free()
			patches.erase(k)
	var built := 0
	for k in need:
		if not patches.has(k):
			patches[k] = _build_patch(k)
			built += 1
			if built > 24: last = Vector2i(999999, 999999); break

func _build_patch(k: Vector2i) -> Array:
	var x0 := k.x * PATCH; var z0 := k.y * PATCH
	var out := []
	# carré entièrement hors des prés : rien à faire
	var any := false
	for c in [Vector2(x0 + 2, z0 + 2), Vector2(x0 + 8, z0 + 2), Vector2(x0 + 2, z0 + 8), Vector2(x0 + 8, z0 + 8), Vector2(x0 + 5, z0 + 5)]:
		var s := WD.sol_at(c.x, c.y)
		if s == WD.Sol.HERBE or s == WD.Sol.EDOLAS: any = true; break
	if not any: return out
	var r := RandomNumberGenerator.new(); r.seed = hash(k)
	var ts := []; var fs := []
	var step := 1.0 / sqrt(density)
	var x := x0
	while x < x0 + PATCH:
		var z := z0
		while z < z0 + PATCH:
			var px := x + r.randf() * step; var pz := z + r.randf() * step
			z += step
			var s := WD.sol_at(px, pz)
			if s != WD.Sol.HERBE and s != WD.Sol.EDOLAS: continue
			var hh := WD.h0(px, pz)
			if hh < WD.SEA + 0.9: continue
			var rd := minf(WD.road_dist(px, pz), WD.road_dist_exact(px, pz))
			if rd < 2.5 + r.randf() * 1.2: continue
			var n := WD.normal(px, pz)
			if n.y < 0.8: continue
			var sc := r.randf_range(0.7, 1.25) * clampf((rd - 1.0) / 3.0, 0.4, 1.0)
			var b := Basis(Vector3.UP, r.randf() * TAU).scaled(Vector3(sc, sc * r.randf_range(0.8, 1.3), sc))
			b = Basis(Quaternion(Vector3.UP, n)) * b
			var t := Transform3D(b, Vector3(px, hh - 0.03, pz))
			if r.randf() < 0.06: fs.append(t)
			else: ts.append(t)
		x += step
	for pair in [[ts, clump, mat], [fs, flower, fmat]]:
		var list: Array = pair[0]
		if list.is_empty(): continue
		var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.mesh = pair[1]
		mm.instance_count = list.size()
		for i in list.size(): mm.set_instance_transform(i, list[i])
		var mi := MultiMeshInstance3D.new(); mi.multimesh = mm; mi.material_override = pair[2]
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
		out.append(mi)
	return out
