class_name Flora extends Node3D
## Végétation et petit mobilier : celle du cœur de Fiora reprise telle quelle de la 1.5.0,
## et partout ailleurs la même règle de semis que la 1.5.0 (forêts, palmiers, rochers, sapins enneigés…),
## générée par carrés autour du joueur. Lampadaires, bancs, jardinières, charrettes, tonneaux, caisses.

const TILE := 320.0
const SUB := 80.0
var nat: Nature
var meshes := {}      # espèce -> [[hi, lo], …]
var mats := {}
var core := {}        # Vector2i(tuile) -> {espèce: [[x,y,z,s,r], …]}
var tiles := {}       # Vector2i -> {"nodes": [...]}
var gen_cache := {}   # Vector2i -> {espèce: [...]}
var pending := {}     # Vector2i -> id de tâche
var results := {}
var mutex := Mutex.new()
var density := 1.0
var hi_r := 170.0
var lo_r := 900.0
var radius := 760.0
var colliders: Colliders
var lamp_points := []
var last_center := Vector2i(999999, 999999)

const PROPS := ["P_lamp", "P_bench", "P_planter", "P_cart", "P_barrel", "P_crate", "P_tree"]
const PROP_R := {"P_lamp": 0.3, "P_bench": 0.75, "P_planter": 0.75, "P_cart": 1.3, "P_barrel": 0.48, "P_crate": 0.55, "P_tree": 0.35}
const FLC := [Color("#e84a6a"), Color("#ffd84a"), Color("#ff8ad8"), Color("#ffffff"), Color("#ff7a3a")]

func setup(quality: int, cols: Colliders) -> void:
	colliders = cols
	density = [0.45, 0.7, 1.0, 1.25][clampi(quality, 0, 3)]
	hi_r = [110.0, 140.0, 175.0, 230.0][clampi(quality, 0, 3)]
	lo_r = [450.0, 650.0, 900.0, 1200.0][clampi(quality, 0, 3)]
	radius = lo_r + TILE * 0.5
	nat = Nature.new(); nat.make_mats()
	_make_mats()
	_make_meshes()
	_load_core()

## ---------- matières ----------
func _geo_mat(alb: String, avg: Vector3, tiling: float, rough: float, mode := 0, detail := 1.0, metal := 0.0) -> ShaderMaterial:
	var m := ShaderMaterial.new(); m.shader = load("res://shaders/geo.gdshader")
	m.set_shader_parameter("alb", load("res://assets/tex/%s_alb.png" % alb))
	m.set_shader_parameter("nrm", load("res://assets/tex/%s_nrm.png" % alb))
	m.set_shader_parameter("avg", avg); m.set_shader_parameter("tiling", tiling)
	m.set_shader_parameter("rough", rough); m.set_shader_parameter("mode", mode)
	m.set_shader_parameter("detail_amount", detail); m.set_shader_parameter("metal", metal)
	return m

func _make_mats():
	mats["wood"] = _geo_mat("wood", Vector3(0.214, 0.103, 0.041), 0.6, 0.8)
	mats["metal"] = _geo_mat("rock", Vector3(0.211, 0.2, 0.177), 0.5, 0.45, 0, 0.2, 0.6)
	mats["stone"] = _geo_mat("ashlar", Vector3(0.243, 0.212, 0.167), 0.4, 0.85)
	mats["glow"] = _geo_mat("plaster", Vector3(0.83, 0.803, 0.757), 0.5, 0.3, 1, 0.0)
	mats["paint"] = _geo_mat("plaster", Vector3(0.83, 0.803, 0.757), 0.5, 0.7, 0, 0.3)
	mats["leaf"] = _geo_mat("grass", Vector3(0.075, 0.131, 0.023), 0.8, 0.85, 2, 0.5)
	var dark := nat.leaf_mat.duplicate() as ShaderMaterial; dark.set_shader_parameter("tint", Color(0.62, 0.72, 0.58)); mats["leaf_dark"] = dark
	var snowm := nat.leaf_mat.duplicate() as ShaderMaterial; snowm.set_shader_parameter("snow", 0.55); snowm.set_shader_parameter("tint", Color(0.8, 0.9, 0.85)); mats["leaf_snow"] = snowm
	for k in [["leaf_pink", Color(1.6, 0.75, 1.35)], ["leaf_teal", Color(0.75, 1.5, 1.35)], ["leaf_violet", Color(1.15, 0.85, 1.7)]]:
		var m := nat.leaf_mat.duplicate() as ShaderMaterial; m.set_shader_parameter("tint", k[1]); mats[k[0]] = m
	var palm := StandardMaterial3D.new(); palm.vertex_color_use_as_albedo = true; palm.cull_mode = BaseMaterial3D.CULL_DISABLED
	palm.roughness = 0.8; palm.diffuse_mode = BaseMaterial3D.DIFFUSE_BURLEY
	palm.backlight_enabled = true; palm.backlight = Color(0.25, 0.35, 0.15)
	mats["palm"] = palm
	for k in [["rock", Color(1, 1, 1)], ["rockSnow", Color(1.25, 1.3, 1.35)], ["rockEdo", Color(0.85, 0.7, 1.15)], ["rockRuin", Color(0.82, 0.78, 0.74)], ["rockRed", Color(1.25, 0.72, 0.5)], ["rockSand", Color(1.2, 1.05, 0.8)]]:
		var m := nat.rock_mat.duplicate() as StandardMaterial3D; m.albedo_color = k[1]; mats[k[0]] = m
	var mush := StandardMaterial3D.new(); mush.vertex_color_use_as_albedo = true; mush.roughness = 0.55; mush.cull_mode = BaseMaterial3D.CULL_DISABLED
	mush.emission_enabled = true; mush.emission = Color(0.25, 0.1, 0.3); mush.emission_energy_multiplier = 0.6
	mats["mush"] = mush

## ---------- formes ----------
func _with_leaf(m: ArrayMesh, leaf: Material) -> ArrayMesh:
	var c := m.duplicate() as ArrayMesh
	if c.get_surface_count() > 1: c.surface_set_material(1, leaf)
	elif c.get_surface_count() == 1: c.surface_set_material(0, leaf)
	return c

func _pair(f: Callable, n: int, seed0: int) -> Array:
	var out := []
	for v in n: out.append([f.call(seed0 + v * 131, 0), f.call(seed0 + v * 131, 1)])
	return out

func _make_meshes():
	meshes["oak"] = _pair(func(s, l): return nat.broadleaf(s, l, "chene" if s % 2 == 0 else "tilleul"), 4, 11)
	meshes["pine"] = _pair(func(s, l): return nat.fir(s, l), 3, 211)
	meshes["birch"] = _pair(func(s, l): return nat.broadleaf(s, l, "bouleau"), 2, 307)
	var snow := []
	for p in _pair(func(s, l): return nat.fir(s, l), 2, 401):
		snow.append([_with_leaf(p[0], mats["leaf_snow"]), _with_leaf(p[1], mats["leaf_snow"])])
	meshes["pineSnow"] = snow
	var dark := []
	for p in _pair(func(s, l): return nat.broadleaf(s, l, "chene"), 2, 503):
		dark.append([_with_leaf(p[0], mats["leaf_dark"]), _with_leaf(p[1], mats["leaf_dark"])])
	meshes["dark"] = dark
	var edo := []
	var lm := ["leaf_pink", "leaf_teal", "leaf_violet"]
	for i in 3:
		var p := [nat.broadleaf(601 + i * 7, 0, "tilleul"), nat.broadleaf(601 + i * 7, 1, "tilleul")]
		edo.append([_with_leaf(p[0], mats[lm[i]]), _with_leaf(p[1], mats[lm[i]])])
	meshes["edo"] = edo
	meshes["palm"] = _pair(func(s, l): return palm(s, l), 3, 701)
	meshes["bush"] = _pair(func(s, l): return nat.bush(s, l, s % 3 == 0), 3, 801)
	var rk := []
	for i in 4:
		var m := nat.rock(900 + i)
		rk.append([m, m])
	meshes["rock"] = rk
	for k in ["rockSnow", "rockEdo", "rockRuin", "rockRed", "rockSand"]:
		var lst := []
		for p in rk:
			var c := (p[0] as ArrayMesh).duplicate() as ArrayMesh
			c.surface_set_material(0, mats[k])
			lst.append([c, c])
		meshes[k] = lst
	meshes["edoMush"] = _pair(func(s, l): return mushroom(s, l), 3, 1001)
	for kind in ["reed", "cattail", "tallgrass"]:
		var kk: String = kind
		meshes[kind] = _pair(func(s, l): return reeds(s, kk, l), 3, 1301 + kind.length() * 7)
	var lv := []
	for i in 3:
		var lily_m := lily(1501 + i)
		lv.append([lily_m, lily_m])
	meshes["lily"] = lv
	for i in 5:
		var f := flowers(1100 + i, FLC[i])
		meshes["flower%d" % i] = [[f, f]]
	for p in PROPS:
		var m := prop(p)
		meshes[p] = [[m, m]]

func palm(seed: int, lod: int) -> ArrayMesh:
	var r := RandomNumberGenerator.new(); r.seed = seed
	var bark := SurfaceTool.new(); bark.begin(Mesh.PRIMITIVE_TRIANGLES)
	var fr := SurfaceTool.new(); fr.begin(Mesh.PRIMITIVE_TRIANGLES)
	var Ht := r.randf_range(6.5, 9.5)
	var az := r.randf() * TAU
	var lean := Vector3(cos(az), 0, sin(az)) * r.randf_range(0.6, 1.6)
	var pts := []; var rad := []
	for i in 9:
		var t := i / 8.0
		pts.append(Vector3(0, t * Ht - 0.3, 0) + lean * pow(t, 1.7))
		rad.append(lerpf(0.26, 0.15, t) * (1.0 + 0.08 * float(i % 2)))
	nat._tube(bark, pts, rad, 0.0, 0.35, 7 if lod == 0 else 4, Color(0.92, 0.82, 0.66))
	var top: Vector3 = pts[8]
	var nf := 10 if lod == 0 else 7
	for f in nf:
		var a := TAU * f / nf + r.randf_range(-0.15, 0.15)
		var dir := Vector3(cos(a), 0, sin(a))
		var side := dir.cross(Vector3.UP)
		var L := r.randf_range(3.2, 4.4)
		var segs := 7 if lod == 0 else 4
		var lift := r.randf_range(0.5, 1.1)
		var prev_c := top
		for s in segs:
			var u0 := float(s) / segs; var u1 := float(s + 1) / segs
			var c0 := top + dir * L * u0 + Vector3(0, lift * u0 - 1.9 * u0 * u0, 0)
			var c1 := top + dir * L * u1 + Vector3(0, lift * u1 - 1.9 * u1 * u1, 0)
			var w0 := sin(PI * minf(u0 + 0.12, 1.0)) * 0.75; var w1 := sin(PI * minf(u1 + 0.12, 1.0)) * 0.75
			var col := Color(0.2, 0.46, 0.14).lerp(Color(0.35, 0.55, 0.18), u0)
			for sd in [-1.0, 1.0]:
				var o0 = c0 + side * sd * w0 + Vector3(0, -0.28 * w0, 0)
				var o1 = c1 + side * sd * w1 + Vector3(0, -0.28 * w1, 0)
				var nrm = (Vector3.UP + side * sd * 0.3).normalized()
				for v in [c0, o0, c1, c1, o0, o1]:
					fr.set_color(Color(col.r, col.g, col.b, u0)); fr.set_normal(nrm); fr.add_vertex(v)
			prev_c = c1
	# noix de coco
	if lod == 0:
		for i in 3:
			var a := TAU * i / 3.0
			var c := top + Vector3(cos(a) * 0.28, -0.35, sin(a) * 0.28)
			var sm := SphereMesh.new(); sm.radius = 0.17; sm.height = 0.34; sm.radial_segments = 6; sm.rings = 4
			var arr := sm.get_mesh_arrays()
			var vv: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]; var nn: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
			var ii: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
			for q in ii:
				fr.set_color(Color(0.4, 0.28, 0.15, 0.0)); fr.set_normal(nn[q]); fr.add_vertex(vv[q] + c)
	var mesh := ArrayMesh.new()
	bark.index(); bark.generate_tangents(); bark.commit(mesh); mesh.surface_set_material(0, nat.bark_mat)
	fr.commit(mesh); mesh.surface_set_material(1, mats["palm"])
	return mesh

func mushroom(seed: int, lod: int) -> ArrayMesh:
	var r := RandomNumberGenerator.new(); r.seed = seed
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var Ht := r.randf_range(2.5, 5.0); var R := Ht * r.randf_range(0.5, 0.75)
	var caps := [Color("#e8a0d8"), Color("#7ad8b8"), Color("#a08ae0")]
	var cap: Color = caps[seed % 3]
	var seg := 12 if lod == 0 else 7
	for i in seg:
		var a0 := TAU * i / seg; var a1 := TAU * (i + 1) / seg
		var d0 := Vector3(cos(a0), 0, sin(a0)); var d1 := Vector3(cos(a1), 0, sin(a1))
		var rb := 0.28 * Ht / 4.0; var rt := 0.2 * Ht / 4.0
		var sc := Color(0.92, 0.88, 0.95)
		for v in [[d0 * rb, d0], [d1 * rt + Vector3(0, Ht, 0), d1], [d1 * rb, d1], [d0 * rb, d0], [d0 * rt + Vector3(0, Ht, 0), d0], [d1 * rt + Vector3(0, Ht, 0), d1]]:
			st.set_color(sc); st.set_normal(v[1]); st.add_vertex(v[0])
		# chapeau (dôme)
		var rings := 5 if lod == 0 else 3
		for k in rings:
			var t0 := float(k) / rings; var t1 := float(k + 1) / rings
			var y0 := Ht + sin(t0 * PI * 0.5) * R * 0.55; var y1 := Ht + sin(t1 * PI * 0.5) * R * 0.55
			var q0 := cos(t0 * PI * 0.5) * R; var q1 := cos(t1 * PI * 0.5) * R
			var cc := cap.lerp(Color.WHITE, 0.15 * float((i + k) % 3 == 0))
			for v in [[d0 * q0 + Vector3(0, y0, 0)], [d1 * q1 + Vector3(0, y1, 0)], [d1 * q0 + Vector3(0, y0, 0)], [d0 * q0 + Vector3(0, y0, 0)], [d0 * q1 + Vector3(0, y1, 0)], [d1 * q1 + Vector3(0, y1, 0)]]:
				var p: Vector3 = v[0]
				st.set_color(cc); st.set_normal((p - Vector3(0, Ht - R * 0.3, 0)).normalized()); st.add_vertex(p)
		# dessous du chapeau
		for v in [Vector3(0, Ht, 0), d0 * R + Vector3(0, Ht, 0), d1 * R + Vector3(0, Ht, 0)]:
			st.set_color(cap.darkened(0.4)); st.set_normal(Vector3.DOWN); st.add_vertex(v)
	var mesh := st.commit(); mesh.surface_set_material(0, mats["mush"])
	return mesh

## roseaux / massettes / hautes herbes : touffes de longues feuilles fines qui ondulent au vent
func reeds(seed: int, kind: String, lod: int) -> ArrayMesh:
	var r := RandomNumberGenerator.new(); r.seed = seed
	var k := Kit.new()
	var n = {"reed": 18, "cattail": 14, "tallgrass": 26}[kind] / (2 if lod == 1 else 1)
	var base := Color(0.16, 0.30, 0.08) if kind != "tallgrass" else Color(0.20, 0.34, 0.09)
	var tip := Color(0.52, 0.56, 0.22) if kind == "reed" else (Color(0.36, 0.48, 0.14) if kind == "cattail" else Color(0.62, 0.62, 0.28))
	for i in n:
		var a := r.randf() * TAU; var rad := sqrt(r.randf()) * (0.32 if kind != "tallgrass" else 0.45)
		var p := Vector3(cos(a) * rad, 0.0, sin(a) * rad)
		var h := r.randf_range(1.1, 1.9) if kind != "tallgrass" else r.randf_range(0.55, 1.05)
		var lean := Vector3(cos(a), 0.0, sin(a)) * r.randf_range(0.05, 0.35) * h + Vector3(r.randf_range(-0.08, 0.08), 0, r.randf_range(-0.08, 0.08))
		var side := Vector3(-sin(a + 1.3), 0.0, cos(a + 1.3))
		var w := r.randf_range(0.018, 0.03) if kind == "reed" else r.randf_range(0.025, 0.045)
		var segs := 4
		var prev_l := p - side * w; var prev_r := p + side * w
		for sgi in segs:
			var t1 := float(sgi + 1) / segs
			var c := p + Vector3(0, h * t1, 0) + lean * t1 * t1
			var ww := w * (1.0 - t1 * 0.85)
			var nl := c - side * ww; var nr := c + side * ww
			var c0 := base.lerp(tip, float(sgi) / segs).srgb_to_linear(); var c1 := base.lerp(tip, t1).srgb_to_linear()
			var sway := clampf(t1 * 0.9, 0.0, 1.0)
			k.tri("leaf", prev_l, prev_r, nr, Color(c0.r, c0.g, c0.b, sway * 0.8))
			k.tri("leaf", prev_l, nr, nl, Color(c1.r, c1.g, c1.b, sway))
			prev_l = nl; prev_r = nr
		if kind == "cattail" and i % 3 == 0:
			var top := p + Vector3(0, h * 0.92, 0) + lean * 0.85
			var bc := Color(0.30, 0.17, 0.08).srgb_to_linear()
			k.box("paint", top + Vector3(0, -0.12, 0), Vector3(0.035, 0.12, 0.035), Basis(Vector3.UP, a), Color(bc.r, bc.g, bc.b))
	return k.commit_mesh({"leaf": mats["leaf"], "paint": mats["paint"]})

## nénuphars : feuilles rondes posées sur l'eau, parfois une fleur rose ou blanche
func lily(seed: int) -> ArrayMesh:
	var r := RandomNumberGenerator.new(); r.seed = seed
	var k := Kit.new()
	for i in r.randi_range(3, 6):
		var c := Vector3(r.randf_range(-0.7, 0.7), 0.0, r.randf_range(-0.7, 0.7))
		var rad := r.randf_range(0.14, 0.3)
		var notch := r.randf() * TAU
		var col := Color(0.12, 0.30, 0.10).lerp(Color(0.24, 0.40, 0.12), r.randf()).srgb_to_linear()
		var seg := 12
		for sgi in seg:
			var a0 := notch + 0.35 + (TAU - 0.7) * float(sgi) / seg; var a1 := notch + 0.35 + (TAU - 0.7) * float(sgi + 1) / seg
			k.tri("leaf", c, c + Vector3(cos(a1), 0, sin(a1)) * rad, c + Vector3(cos(a0), 0, sin(a0)) * rad, Color(col.r, col.g, col.b, 0.0))
		if r.randf() < 0.3:
			var fc := (Color(1.0, 0.72, 0.85) if r.randf() < 0.6 else Color(1.0, 0.98, 0.94)).srgb_to_linear()
			for pi in 6:
				var a := TAU * pi / 6.0
				k.box("paint", c + Vector3(cos(a) * 0.05, 0.05, sin(a) * 0.05), Vector3(0.035, 0.02, 0.06), Basis(Vector3.UP, -a), fc)
			k.box("glow", c + Vector3(0, 0.07, 0), Vector3(0.025, 0.02, 0.025), Basis.IDENTITY, Color(1.0, 0.85, 0.3))
	return k.commit_mesh({"leaf": mats["leaf"], "paint": mats["paint"], "glow": mats["paint"]})

func flowers(seed: int, col: Color) -> ArrayMesh:
	var r := RandomNumberGenerator.new(); r.seed = seed
	var k := Kit.new()
	var stem := Color(0.22, 0.45, 0.16).srgb_to_linear()
	var c := col.srgb_to_linear()
	for i in 7:
		var p := Vector3(r.randf_range(-0.35, 0.35), 0, r.randf_range(-0.35, 0.35))
		var h := r.randf_range(0.25, 0.45)
		k.box("leaf", p + Vector3(0, h * 0.5, 0), Vector3(0.012, h * 0.5, 0.012), Basis.IDENTITY, Color(stem.r, stem.g, stem.b, 0.1))
		k.box("leaf", p + Vector3(0, 0.05, 0), Vector3(0.06, 0.04, 0.06), Basis(Vector3.UP, r.randf() * 3.0), Color(stem.r, stem.g, stem.b, 0.05))
		k.box("paint", p + Vector3(0, h + 0.03, 0), Vector3(0.05, 0.03, 0.05), Basis(Vector3.UP, r.randf() * 3.0), c)
	return k.commit_mesh({"leaf": mats["leaf"], "paint": mats["paint"]})

func prop(t: String) -> ArrayMesh:
	var k := Kit.new()
	var dark := Color(0.16, 0.16, 0.17).srgb_to_linear()
	var wood := Color(0.55, 0.4, 0.26).srgb_to_linear()
	var stone := Color(0.66, 0.61, 0.55).srgb_to_linear()
	var B := Basis.IDENTITY
	match t:
		"P_lamp":
			k.cyl("metal", Vector3(0, -0.2, 0), Vector3(0, 0.5, 0), 0.22, 0.15, 8, dark)
			k.cyl("metal", Vector3(0, 0.5, 0), Vector3(0, 3.0, 0), 0.075, 0.06, 8, dark)
			k.cyl("metal", Vector3(0, 1.2, 0), Vector3(0, 1.3, 0), 0.11, 0.11, 8, dark)
			k.box("metal", Vector3(0, 3.02, 0), Vector3(0.24, 0.03, 0.24), B, dark)
			k.box("glow", Vector3(0, 3.32, 0), Vector3(0.18, 0.27, 0.18), B, Color(1.0, 0.78, 0.45).srgb_to_linear())
			for sx in [-1.0, 1.0]:
				for sz in [-1.0, 1.0]:
					k.box("metal", Vector3(sx * 0.19, 3.32, sz * 0.19), Vector3(0.02, 0.29, 0.02), B, dark)
			k.cyl("metal", Vector3(0, 3.6, 0), Vector3(0, 3.95, 0), 0.3, 0.02, 8, dark)
			k.cyl("metal", Vector3(0, 3.95, 0), Vector3(0, 4.1, 0), 0.04, 0.02, 4, dark)
		"P_bench":
			for i in 3:
				k.box("wood", Vector3(0, 0.47, -0.16 + i * 0.16), Vector3(0.9, 0.025, 0.065), B, wood)
			for i in 2:
				k.box("wood", Vector3(0, 0.72 + i * 0.17, -0.27), Vector3(0.9, 0.06, 0.02), Basis(Vector3.RIGHT, -0.15), wood)
			for sx in [-0.78, 0.78]:
				k.box("metal", Vector3(sx, 0.22, 0.0), Vector3(0.03, 0.24, 0.24), B, dark)
				k.box("metal", Vector3(sx, 0.72, -0.27), Vector3(0.03, 0.28, 0.03), B, dark)
				k.box("metal", Vector3(sx, 0.62, 0.0), Vector3(0.03, 0.03, 0.24), B, dark)
		"P_planter":
			k.box("stone", Vector3(0, 0.27, 0), Vector3(0.65, 0.28, 0.35), B, stone)
			k.box("stone", Vector3(0, 0.56, 0), Vector3(0.7, 0.03, 0.4), B, stone * 0.9)
			k.box("wood", Vector3(0, 0.57, 0), Vector3(0.6, 0.02, 0.3), B, Color(0.25, 0.17, 0.1).srgb_to_linear())
			var r := RandomNumberGenerator.new(); r.seed = 77
			for i in 9:
				var p := Vector3(-0.5 + (i % 5) * 0.25, 0.7, -0.12 + (i / 5) * 0.24)
				var lf := Color(0.24, 0.5, 0.2).srgb_to_linear(); lf.a = 0.15
				k.box("leaf", p, Vector3(0.12, 0.1, 0.1), Basis(Vector3.UP, r.randf() * 2.0), lf)
				k.box("paint", p + Vector3(0, 0.1, 0), Vector3(0.05, 0.05, 0.05), B, (FLC[i % 5] as Color).srgb_to_linear())
		"P_cart":
			k.box("wood", Vector3(0, 0.75, 0), Vector3(1.2, 0.06, 0.65), B, wood)
			for sz in [-0.62, 0.62]:
				k.box("wood", Vector3(0, 0.98, sz), Vector3(1.2, 0.2, 0.03), B, wood * 0.9)
			for sx in [-1.17, 1.17]:
				k.box("wood", Vector3(sx, 0.98, 0), Vector3(0.03, 0.2, 0.65), B, wood * 0.9)
			for sx in [-0.7, 0.7]:
				for sz in [-0.72, 0.72]:
					k.cyl("wood", Vector3(sx, 0.45, sz - 0.05), Vector3(sx, 0.45, sz + 0.05), 0.45, 0.45, 12, wood * 0.7)
			k.box("wood", Vector3(1.9, 0.62, 0.2), Vector3(0.7, 0.03, 0.03), B, wood * 0.8)
			k.box("wood", Vector3(1.9, 0.62, -0.2), Vector3(0.7, 0.03, 0.03), B, wood * 0.8)
			k.box("wood", Vector3(0.3, 1.1, 0), Vector3(0.3, 0.25, 0.3), B, Color(0.78, 0.62, 0.38).srgb_to_linear())
			var lc := Color(0.3, 0.6, 0.25).srgb_to_linear(); lc.a = 0.1
			k.box("leaf", Vector3(-0.5, 1.05, 0.05), Vector3(0.35, 0.22, 0.3), B, lc)
		"P_barrel":
			k.cyl("wood", Vector3(0, 0, 0), Vector3(0, 0.5, 0), 0.4, 0.45, 12, wood, false)
			k.cyl("wood", Vector3(0, 0.5, 0), Vector3(0, 1.0, 0), 0.45, 0.4, 12, wood, true)
			for y in [0.15, 0.85]:
				k.cyl("metal", Vector3(0, y - 0.03, 0), Vector3(0, y + 0.03, 0), 0.445, 0.445, 12, dark, false)
		"P_crate":
			k.box("wood", Vector3(0, 0.45, 0), Vector3(0.45, 0.45, 0.45), B, Color(0.66, 0.5, 0.29).srgb_to_linear())
			for y in [0.1, 0.8]:
				k.box("wood", Vector3(0, y, 0), Vector3(0.47, 0.04, 0.47), B, Color(0.48, 0.35, 0.2).srgb_to_linear(), 15)
			k.box("wood", Vector3(0, 0.45, 0.46), Vector3(0.04, 0.42, 0.01), Basis(Vector3.BACK, 0.78), Color(0.48, 0.35, 0.2).srgb_to_linear(), 1)
		"P_tree":
			k.cyl("stone", Vector3(0, -0.05, 0), Vector3(0, 0.12, 0), 0.9, 0.9, 10, stone)
	var m := k.commit_mesh(mats)
	if t == "P_tree":
		var tr := nat.broadleaf(1303, 0, "tilleul")
		for s in tr.get_surface_count():
			m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, _scaled(tr.surface_get_arrays(s), 0.45))
			m.surface_set_material(m.get_surface_count() - 1, tr.surface_get_material(s))
	return m

func _scaled(arr: Array, s: float) -> Array:
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	for i in v.size(): v[i] *= s
	arr[Mesh.ARRAY_VERTEX] = v
	return arr

## ---------- végétation d'origine (cœur de Fiora) ----------
func _key(t: String) -> String:
	if t.begins_with("oak"): return "oak"
	if t.begins_with("bush"): return "bush"
	if t.begins_with("edoMush"): return "edoMush"
	if t.begins_with("edo"): return "edo"
	return t

func _load_core():
	var v: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/world/vegetation.json"))
	var n := 0
	for t in v:
		if t.begins_with("g"): continue
		var sp := _key(t)
		if not meshes.has(sp): continue
		var a: Array = v[t]
		for i in range(0, a.size(), 5):
			var x: float = a[i]; var z: float = a[i + 2]
			var key := Vector2i(floori(x / TILE), floori(z / TILE))
			if not core.has(key): core[key] = {}
			if not core[key].has(sp): core[key][sp] = []
			core[key][sp].append([x, float(a[i + 1]), z, float(a[i + 3]), float(a[i + 4])])
			n += 1
			if sp == "P_lamp": lamp_points.append(Vector3(x, float(a[i + 1]) + 3.3, z))
	print("végétation d'origine : ", n)

## ---------- semis procédural (même règle que la 1.5.0) ----------
func _gen_tile(key: Vector2i) -> Dictionary:
	var out := {}
	var circles := []
	var add := func(sp: String, x: float, y: float, z: float, s: float, rr: float):
		if not out.has(sp): out[sp] = []
		out[sp].append([x, y, z, s, rr])
	var tw := []
	var cx0 := key.x * TILE; var cz0 := key.y * TILE
	for t in WD.towns:
		if absf(t.x - (cx0 + TILE * 0.5)) < t.r + TILE and absf(t.z - (cz0 + TILE * 0.5)) < t.r + TILE: tw.append(t)
	var rng := RandomNumberGenerator.new()
	var cn := int(TILE / SUB)
	for a in cn:
		for b in cn:
			var ci := floori(cx0 / SUB) + a; var cj := floori(cz0 / SUB) + b
			rng.seed = (absi((ci * 73856093) ^ (cj * 19349663)) % 2147483646) + 1
			var x0 := ci * SUB; var z0 := cj * SUB
			for k in int(round(120.0 * density)):
				var x := x0 + rng.randf() * SUB; var z := z0 + rng.randf() * SUB
				var q0 := rng.randf()
				if WD.CORE.has_point(Vector2(x, z)) and q0 < 0.45: continue
				var busy := false
				for t in tw:
					if Vector2(x - t.x, z - t.z).length() < t.r + 6.0: busy = true; break
				if busy: continue
				var h := WD.h0(x, z)
				if h < 0.4: continue
				if WD.road_dist(x, z) < 4.5 or WD.road_dist_exact(x, z) < 4.5: continue
				var r := WD.region_at(x, z)
				var n := sin(x * 0.021) * cos(z * 0.019) + 0.5 * sin(x * 0.07 + z * 0.05)
				var q := rng.randf()
				var s1 := rng.randf(); var s2 := rng.randf(); var ry := rng.randf() * TAU
				var slope := 1.0 - WD.normal(x, z).y
				if slope > 0.45 and q > 0.3: continue
				var tree := ""; var sc := 1.0; var rock := ""
				if h > 30.0:
					if q > 0.75: rock = "rockSnow"; sc = 1.0 + s1 * 1.8
				elif r in ["nordlointain", "nord", "kunugi"]:
					if n < -0.3 and q > 0.25: continue
					if q < 0.72: tree = "pineSnow" if h > 14.0 else "pine"; sc = 1.0 + s1 * 0.7
					elif q < 0.88: tree = "birch"
					else: rock = "rock"; sc = 0.7 + s1 * 1.4
				elif r == "estlointain":
					if n < 0.15 and q > 0.2: continue
					if h < 2.4:
						if q > 0.5: tree = "palm"
					elif q < 0.45: tree = "oak" if s2 > 0.5 else "birch"; sc = 0.9 + s1 * 0.8
					elif q < 0.8: tree = "bush"; sc = 0.8 + s1 * 0.6
					else: rock = "rockSand"; sc = 0.6 + s1
				elif r == "sudextreme":
					if n < -0.45 and q > 0.3: continue
					if h < 2.4: tree = "palm"; sc = 1.1
					elif q < 0.3: tree = "dark"; sc = 1.1 + s1 * 0.8
					elif q < 0.55: tree = "palm"; sc = 1.2 + s1 * 0.6
					elif q < 0.75: tree = "oak"; sc = 1.0 + s1 * 0.6
					else: tree = "bush"; sc = 1.0 + s1 * 0.8
				elif r == "worth":
					if q < 0.7: tree = "dark"; sc = 1.0 + s1 * 0.7
					else: tree = "bush"; sc = 1.0 + s1 * 0.6
				elif r in ["foret", "shiro"]:
					if q < 0.75: tree = "pine" if s2 > 0.6 else "oak"; sc = 1.0 + s1 * 0.8
					else: tree = "bush"; sc = 0.9 + s1 * 0.6
				elif r in ["desert", "cotesable", "sablor", "kharzem", "campnomade"]:
					if q > 0.93: rock = "rockSand"; sc = 0.6 + s1 * 1.4
					elif h < 3.0 and q < 0.25: tree = "palm"
					else: continue
				elif r == "canyon":
					if q > 0.85: rock = "rockRed"; sc = 0.8 + s1 * 2.0
					else: continue
				elif r in ["givre", "banquise", "lacgele", "givremonts", "aurores", "neves", "portbanquise", "givrelune"]:
					if q < 0.16: tree = "pineSnow"; sc = 0.9 + s1 * 0.6
					elif q > 0.9: rock = "rockSnow"; sc = 0.6 + s1 * 1.4
					else: continue
				elif r == "edolas":
					if q < 0.35: tree = "edo"; sc = 1.0 + s1 * 0.8
					elif q < 0.55: tree = "edoMush"; sc = 0.8 + s1 * 0.8
					elif q > 0.9: rock = "rockEdo"; sc = 0.6 + s1
					else: continue
				elif r in ["ocean", "iles", "archipel", "tenro"]:
					if h < 3.0 or q < 0.4: tree = "palm" if q < 0.7 else ""
					elif q < 0.8: tree = "oak"
					else: tree = "bush"
					if tree == "": continue
				else:
					if n < -0.1 and q > 0.3: continue
					if h < 2.2:
						if q > 0.6: tree = "palm"
						else: continue
					elif q < 0.55: tree = "pine" if s2 > 0.7 else ("birch" if rng.randf() > 0.5 else "oak"); sc = 0.9 + s1 * 0.7
					elif q < 0.8: tree = "bush"; sc = 0.8 + s1 * 0.6
					else: rock = "rock"; sc = 0.5 + s1 * 1.4
				if tree != "":
					add.call(tree, x, h, z, sc, ry)
					if tree != "bush": circles.append([x, z, (0.45 if tree == "palm" else 0.55) * sc])
				elif rock != "":
					add.call(rock, x, h - 0.2 * sc, z, sc, ry)
					if sc > 0.8: circles.append([x, z, sc * 0.9])
			# berges des rivières et des lacs : roseaux, massettes, hautes herbes, nénuphars
			var lo_h := 1e9; var hi_h := -1e9
			for q in [Vector2(0.1, 0.1), Vector2(0.9, 0.1), Vector2(0.1, 0.9), Vector2(0.9, 0.9), Vector2(0.5, 0.5), Vector2(0.5, 0.1), Vector2(0.1, 0.5), Vector2(0.9, 0.5), Vector2(0.5, 0.9)]:
				var hq := WD.h0(x0 + q.x * SUB, z0 + q.y * SUB)
				lo_h = minf(lo_h, hq); hi_h = maxf(hi_h, hq)
			if lo_h < WD.SEA + 0.4 and hi_h > WD.SEA - 0.9:
				var stp := 1.6 / sqrt(maxf(density, 0.3))
				var bx := x0
				while bx < x0 + SUB:
					var bz := z0
					while bz < z0 + SUB:
						var x := bx + rng.randf() * stp; var z := bz + rng.randf() * stp
						bz += stp
						var h := WD.h0(x, z)
						if h < WD.SEA - 0.75 or h > WD.SEA + 1.4: continue
						var busy := false
						for t in tw:
							if Vector2(x - t.x, z - t.z).length() < t.r + 4.0: busy = true; break
						if busy or WD.road_dist_exact(x, z) < 3.5: continue
						# berges herbeuses seulement (pas les plages de sable ni la neige)
						var grassy := false; var bad := false
						for o in [Vector2(0, 0), Vector2(8, 0), Vector2(-8, 0), Vector2(0, 8), Vector2(0, -8)]:
							var sc := WD.sol_at(x + o.x, z + o.y)
							if sc == WD.Sol.HERBE or sc == WD.Sol.EDOLAS: grassy = true
							elif sc == WD.Sol.NEIGE or sc == WD.Sol.PAVES: bad = true
						if not grassy or bad: continue
						var clump := sin(x * 0.19 + z * 0.07) * cos(z * 0.23 - x * 0.05) + 0.4 * sin(x * 0.61 + z * 0.47)
						var q := rng.randf()
						if h < WD.SEA - 0.2:
							if q < 0.07 and clump > 0.1: add.call("lily", x, WD.SEA + 0.015, z, rng.randf_range(0.8, 1.3), rng.randf() * TAU)
						elif h < WD.SEA + 0.6:
							if clump > -0.45 and q < 0.6:
								add.call("cattail" if rng.randf() < 0.3 else "reed", x, h, z, rng.randf_range(0.75, 1.25), rng.randf() * TAU)
						elif q < 0.18 and clump > -0.6:
							add.call("tallgrass", x, h, z, rng.randf_range(0.8, 1.3), rng.randf() * TAU)
					bx += stp
			# fleurs le long des prés
			for k in int(round(26.0 * density)):
				var x := x0 + rng.randf() * SUB; var z := z0 + rng.randf() * SUB
				var c := rng.randi() % 5
				if WD.sol_at(x, z) != WD.Sol.HERBE: continue
				var h := WD.h0(x, z)
				if h < 0.4 or h > 22.0 or WD.road_dist(x, z) < 3.0 or WD.road_dist_exact(x, z) < 3.0: continue
				var busy := false
				for t in tw:
					if Vector2(x - t.x, z - t.z).length() < t.r + 1.0: busy = true; break
				if busy: continue
				add.call("flower%d" % c, x, h, z, 0.8 + rng.randf() * 0.5, rng.randf() * TAU)
	out["_circles"] = circles
	return out

func _job(key: Vector2i):
	var d := _gen_tile(key)
	mutex.lock(); results[key] = d; mutex.unlock()

## ---------- affichage par tuiles autour du joueur ----------
func update_center(p: Vector3) -> void:
	# résultats des tâches terminées
	mutex.lock()
	var done := results.duplicate(); results.clear()
	mutex.unlock()
	for key in done:
		if pending.has(key):
			WorkerThreadPool.wait_for_task_completion(pending[key]); pending.erase(key)
		var d: Dictionary = done[key]
		for c in d.get("_circles", []): colliders.add_circle(c[0], c[1], c[2])
		d.erase("_circles")
		gen_cache[key] = d
	var c := Vector2i(floori(p.x / TILE), floori(p.z / TILE))
	var R := int(ceil(radius / TILE))
	var want := {}
	for a in range(-R, R + 1):
		for b in range(-R, R + 1):
			var key := c + Vector2i(a, b)
			var mid := Vector2((key.x + 0.5) * TILE, (key.y + 0.5) * TILE)
			if mid.distance_to(Vector2(p.x, p.z)) < radius: want[key] = true
	for key in tiles.keys():
		if not want.has(key):
			for nd in tiles[key]: (nd as Node).queue_free()
			tiles.erase(key)
	# une tuile construite par appel (pas d'à-coups)
	var built := 0
	var order := want.keys()
	order.sort_custom(func(k1, k2): return (k1 - c).length_squared() < (k2 - c).length_squared())
	for key in order:
		if tiles.has(key): continue
		if not gen_cache.has(key):
			if not pending.has(key):
				pending[key] = WorkerThreadPool.add_task(_job.bind(key))
			continue
		if built >= 1: break
		tiles[key] = _build_tile(key)
		built += 1

func ready_near(p: Vector3) -> bool:
	var c := Vector2i(floori(p.x / TILE), floori(p.z / TILE))
	return tiles.has(c)

func _build_tile(key: Vector2i) -> Array:
	var nodes := []
	var lists := {}
	for src in [core.get(key, {}), gen_cache.get(key, {})]:
		for sp in src:
			if not lists.has(sp): lists[sp] = []
			lists[sp].append_array(src[sp])
	for sp in lists:
		var lst: Array = lists[sp]
		var variants: Array = meshes[sp]
		var small: bool = sp.begins_with("flower") or sp == "bush" or sp.begins_with("P_") or sp.begins_with("rock") or sp in ["reed", "cattail", "tallgrass", "lily"]
		var near := hi_r * (0.45 if sp.begins_with("flower") else (0.6 if small else 1.0))
		var far := 0.0 if sp.begins_with("flower") else (lo_r * 0.45 if small else lo_r)
		var scale := 0.62 if sp in ["oak", "dark", "birch", "edo", "pine", "pineSnow"] else 1.0
		# haut détail : par carrés de 80 m ; lointain : toute la tuile
		var hi := {}; var lo := {}
		for i in lst.size():
			var e: Array = lst[i]
			var v := i % variants.size()
			var s: float = e[3] * scale
			var t := Transform3D(Basis(Vector3.UP, e[4]).scaled(Vector3(s, s, s)), Vector3(e[0], e[1] - 0.05, e[2]))
			var kh := Vector3i(floori(e[0] / SUB), floori(e[2] / SUB), v)
			if not hi.has(kh): hi[kh] = []
			hi[kh].append(t)
			if far > 0.0:
				if not lo.has(v): lo[v] = []
				lo[v].append(t)
		for kh in hi:
			nodes.append(_mmi(variants[kh.z][0], hi[kh], 0.0, near, not sp.begins_with("flower") and sp != "lily"))
		for v in lo:
			nodes.append(_mmi(variants[v][1], lo[v], near - 8.0, far, false))
	return nodes

func _mmi(mesh: Mesh, list: Array, r0: float, r1: float, shadows: bool) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = list.size()
	for i in list.size(): mm.set_instance_transform(i, list[i])
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.visibility_range_begin = r0
	mi.visibility_range_end = r1
	mi.visibility_range_begin_margin = 8.0 if r0 > 0.0 else 0.0
	mi.visibility_range_end_margin = 10.0
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadows else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	return mi
