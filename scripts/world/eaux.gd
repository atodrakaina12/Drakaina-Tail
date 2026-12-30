class_name Eaux extends Node3D
## La mer (une grande nappe qui suit la caméra), les lacs (à leur niveau) et les rivières
## (des rubans posés sur leur lit), d'après eaux.bin préparé par tools/gen/cuire.py.

var sea: MeshInstance3D
var sea_mat: ShaderMaterial
var lake_mat: ShaderMaterial
var ice_mat: StandardMaterial3D
var river_mat: ShaderMaterial
var foam_mat: ShaderMaterial
var lakes := []      # [{niveau, centre}]
var lake_cells := {} # Vector2i (cases de 16 m) -> niveau du lac
const NV := 2048    # niveaux de l'eau des lacs et des rivières, par case de 16 m (-1000 : pas d'eau)
var niveaux := PackedFloat32Array()
var chutes := 0      # nombre de chutes d'eau (pied d'écume)
var stride := 6      # nombres par point de rivière : x, z, niveau, lit, demi-largeurs gauche et droite
## pour les sons : les points des rivières (x, z, demi-largeur, pente) rangés par cases de 32 m, les pieds des chutes
var riv_pts := PackedFloat32Array()
var riv_cases := {}          # Vector2i (cases de 32 m) -> PackedInt32Array des points
var chutes_pos := PackedVector3Array()

func setup() -> void:
	var nrm: Texture2D = load("res://assets/tex/water_nrm.png")
	var foam: Texture2D = load("res://assets/tex/foam.png")
	var caus: Texture2D = load("res://assets/tex/caustiques.png")
	# mer : turquoise sur le sable, bleu profond au large
	sea_mat = _water("res://shaders/ocean.gdshader", nrm, foam, caus, Vector3(0.36, 0.075, 0.05), Vector3(0.0, 0.012, 0.03), 0.0)
	var pm := PlaneMesh.new(); pm.size = Vector2(90000, 90000); pm.subdivide_width = 8; pm.subdivide_depth = 8
	sea = MeshInstance3D.new(); sea.name = "Mer"; sea.mesh = pm; sea.material_override = sea_mat
	sea.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(sea)
	# lacs : eau claire, un peu verte
	lake_mat = _water("res://shaders/lac.gdshader", nrm, foam, caus, Vector3(0.45, 0.12, 0.09), Vector3(0.004, 0.013, 0.011), 0.0)
	ice_mat = StandardMaterial3D.new()
	ice_mat.albedo_color = Color(0.80, 0.88, 0.93)
	ice_mat.roughness = 0.18
	ice_mat.normal_enabled = true; ice_mat.normal_texture = nrm; ice_mat.normal_scale = 0.25
	ice_mat.uv1_triplanar = true; ice_mat.uv1_world_triplanar = true; ice_mat.uv1_scale = Vector3(0.08, 0.08, 0.08)
	# rivières : un peu chargées (vert-brun)
	river_mat = _water("res://shaders/riviere.gdshader", nrm, foam, caus, Vector3(0.5, 0.16, 0.13), Vector3(0.008, 0.015, 0.01), 0.1)
	foam_mat = ShaderMaterial.new(); foam_mat.shader = load("res://shaders/ecume.gdshader")
	foam_mat.set_shader_parameter("foam_tex", foam)
	_load()

func _water(path: String, nrm: Texture2D, foam: Texture2D, caus: Texture2D, absorb: Vector3, diff: Vector3, trouble: float) -> ShaderMaterial:
	var m := ShaderMaterial.new(); m.shader = load(path)
	m.set_shader_parameter("nrm_tex", nrm)
	m.set_shader_parameter("foam_tex", foam)
	m.set_shader_parameter("caus_tex", caus)
	m.set_shader_parameter("absorption", absorb)
	m.set_shader_parameter("diffusion", diff)
	m.set_shader_parameter("trouble", trouble)
	return m

func _load() -> void:
	niveaux.resize(NV * NV)
	niveaux.fill(-1000.0)
	add_to_group("eaux")
	var f := FileAccess.open("res://assets/monde/eaux.bin", FileAccess.READ)
	if f == null: return
	var magic := f.get_buffer(4).get_string_from_ascii()
	if magic != "EAU1" and magic != "EAU2": return
	stride = 4 if magic == "EAU1" else 6
	var nl := f.get_32(); var nr := f.get_32()
	for k in nl:
		var lvl := f.get_float(); var cnt := f.get_32()
		var xs := f.get_buffer(cnt * 2); var ys := f.get_buffer(cnt * 2)
		_lake_mesh(lvl, xs, ys, cnt)
	for k in nr:
		var n := f.get_32()
		var pts := f.get_buffer(n * stride * 4).to_float32_array()
		_river_mesh(pts, n)

## lac : un carré de 16 m par case sous l'eau (le rivage est là où le sol sort de l'eau)
func _lake_mesh(lvl: float, xs: PackedByteArray, ys: PackedByteArray, cnt: int) -> void:
	var v := PackedVector3Array(); var idx := PackedInt32Array()
	var c := Vector2.ZERO
	for i in cnt:
		var gx := xs.decode_u16(i * 2); var gy := ys.decode_u16(i * 2)
		var x0 := gx * 16.0 - WD.HALF; var z0 := gy * 16.0 - WD.HALF
		lake_cells[Vector2i(gx, gy)] = lvl
		if gx < NV and gy < NV: niveaux[gy * NV + gx] = maxf(niveaux[gy * NV + gx], lvl)
		var b := v.size()
		v.append_array([Vector3(x0, lvl, z0), Vector3(x0 + 16.0, lvl, z0), Vector3(x0, lvl, z0 + 16.0), Vector3(x0 + 16.0, lvl, z0 + 16.0)])
		idx.append_array([b, b + 1, b + 2, b + 1, b + 3, b + 2])
		c += Vector2(x0, z0)
	c /= maxf(1.0, cnt)
	var n := PackedVector3Array(); n.resize(v.size()); n.fill(Vector3.UP)
	var arr := []; arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v; arr[Mesh.ARRAY_NORMAL] = n; arr[Mesh.ARRAY_INDEX] = idx
	var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var mi := MeshInstance3D.new(); mi.mesh = m; mi.name = "Lac"
	# le lac Gelé (grand nord) est pris par la glace
	var frozen := c.y < -9000.0 and lvl > 60.0
	if frozen:
		# on marche sur la glace : pas d'eau à cet endroit pour la nage
		for i in cnt:
			var gx2 := xs.decode_u16(i * 2); var gy2 := ys.decode_u16(i * 2)
			lake_cells.erase(Vector2i(gx2, gy2))
			if gx2 < NV and gy2 < NV: niveaux[gy2 * NV + gx2] = -1000.0
	mi.material_override = ice_mat if frozen else lake_mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	if frozen:
		var body := StaticBody3D.new(); var cs := CollisionShape3D.new()
		var sh := ConcavePolygonShape3D.new()
		var faces := PackedVector3Array()
		for i in idx: faces.append(v[i])
		sh.set_faces(faces); cs.shape = sh; body.add_child(cs); add_child(body)
	lakes.append({"niveau": lvl, "centre": c, "gele": frozen})

## rivière : ruban de part et d'autre du tracé, un peu plus large que le lit. Il suit la pente du lit
## jusque dans les torrents : là où ça descend fort, le shader en fait de l'eau blanche (rapides,
## cascades) ; au pied des chutes, une nappe d'écume.
func _river_mesh(p: PackedFloat32Array, n: int) -> void:
	if n < 2: return
	var S := stride
	var v := PackedVector3Array(); var uv := PackedVector2Array(); var uv2 := PackedVector2Array(); var col := PackedColorArray(); var idx := PackedInt32Array()
	var fv := PackedVector3Array(); var fuv := PackedVector2Array(); var fidx := PackedInt32Array()
	var along := 0.0
	for k in n:
		var x := p[k * S]; var z := p[k * S + 1]; var y := p[k * S + 2]; var w := p[k * S + 3]
		var ka := maxi(k - 2, 0); var kb := mini(k + 2, n - 1)
		var d := Vector2(p[kb * S] - p[ka * S], p[kb * S + 1] - p[ka * S + 1]).normalized()
		var side := Vector2(-d.y, d.x)
		if k > 0: along += Vector3(x - p[(k - 1) * S], y - p[(k - 1) * S + 2], z - p[(k - 1) * S + 1]).length()
		var slope := 0.0
		if kb > ka: slope = (p[ka * S + 2] - p[kb * S + 2]) / maxf(1.0, Vector2(p[kb * S] - p[ka * S], p[kb * S + 1] - p[ka * S + 1]).length())
		slope = maxf(slope, 0.0)
		var spd := clampf(0.35 + slope * 60.0, 0.3, 3.5)
		if k % 2 == 0:
			var kc := Vector2i(floori(x / 32.0), floori(z / 32.0))
			var lst: PackedInt32Array = riv_cases.get(kc, PackedInt32Array())
			lst.append(riv_pts.size() / 4)
			riv_cases[kc] = lst
			riv_pts.append_array([x, z, w * 0.5 + 2.0, slope])
		# largeur réelle de l'eau de chaque côté (là où le sol remonte), sinon le lit et 3 m
		var hl := w * 0.5 + 3.0
		var hr := hl
		if S >= 6:
			hl = p[k * S + 4] + 1.5; hr = p[k * S + 5] + 1.5
		v.append(Vector3(x + side.x * hl, y + 0.04, z + side.y * hl))
		v.append(Vector3(x - side.x * hr, y + 0.04, z - side.y * hr))
		# niveau de l'eau sous la rivière (pour nager dans les rivières profondes)
		var steps := maxi(1, int((hl + hr) / 4.0))
		for t in [0.0, 0.5]:
			var bx := x; var bz := z; var by := y
			if t > 0.0 and k > 0:
				bx = lerpf(x, p[(k - 1) * S], 0.5); bz = lerpf(z, p[(k - 1) * S + 1], 0.5); by = lerpf(y, p[(k - 1) * S + 2], 0.5)
			for q in steps + 1:
				var off := lerpf(-hr, hl, float(q) / steps)
				var gx := floori((bx + side.x * off + WD.HALF) / 16.0); var gz := floori((bz + side.y * off + WD.HALF) / 16.0)
				if gx >= 0 and gz >= 0 and gx < NV and gz < NV:
					var o := gz * NV + gx
					niveaux[o] = maxf(niveaux[o], by)
		uv.append(Vector2(0.0, along)); uv.append(Vector2(1.0, along))
		uv2.append(d); uv2.append(d)
		var c := Color((hl + hr) / 100.0, spd / 4.0, clampf(slope, 0.0, 1.0))
		col.append(c); col.append(c)
		if k > 0:
			var b := k * 2
			idx.append_array([b - 2, b - 1, b, b - 1, b + 1, b])
		# pied d'une chute : la pente s'arrête après une forte descente
		if k > 0 and k < n - 1:
			var drop := p[(k - 1) * S + 2] - y
			var next := y - p[(k + 1) * S + 2]
			if drop > 2.5 and next < 1.5:
				var s := w * 0.5 + 3.0 + minf(drop, 20.0) * 0.15
				var L := s * 1.6
				var o := Vector3(x, y + 0.08, z)
				chutes_pos.append(Vector3(x, y + 1.0, z))
				var ax := Vector3(side.x, 0.0, side.y) * s
				var az := Vector3(d.x, 0.0, d.y)
				var q := fv.size()
				fv.append_array([o - ax - az * (L * 0.4), o + ax - az * (L * 0.4), o - ax + az * (L * 0.6), o + ax + az * (L * 0.6)])
				fuv.append_array([Vector2(0, 0), Vector2(1, 0), Vector2(0, 1), Vector2(1, 1)])
				fidx.append_array([q, q + 1, q + 2, q + 1, q + 3, q + 2])
	var nn := PackedVector3Array(); nn.resize(v.size()); nn.fill(Vector3.UP)
	var arr := []; arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v; arr[Mesh.ARRAY_NORMAL] = nn; arr[Mesh.ARRAY_TEX_UV] = uv; arr[Mesh.ARRAY_TEX_UV2] = uv2
	arr[Mesh.ARRAY_COLOR] = col; arr[Mesh.ARRAY_INDEX] = idx
	var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var mi := MeshInstance3D.new(); mi.mesh = m; mi.name = "Riviere"; mi.material_override = river_mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	if not fidx.is_empty():
		var fn := PackedVector3Array(); fn.resize(fv.size()); fn.fill(Vector3.UP)
		var fa := []; fa.resize(Mesh.ARRAY_MAX)
		fa[Mesh.ARRAY_VERTEX] = fv; fa[Mesh.ARRAY_NORMAL] = fn; fa[Mesh.ARRAY_TEX_UV] = fuv; fa[Mesh.ARRAY_INDEX] = fidx
		var fm := ArrayMesh.new(); fm.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, fa)
		var fmi := MeshInstance3D.new(); fmi.mesh = fm; fmi.name = "Ecume"; fmi.material_override = foam_mat
		fmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(fmi)
		chutes += fidx.size() / 6

func follow(cam: Vector3) -> void:
	if sea:
		sea.position = Vector3(snappedf(cam.x, 64.0), WD.SEA, snappedf(cam.z, 64.0))

## niveau de l'eau sous un point (mer, lac ou rivière), -1000 s'il n'y en a pas
func water_level(x: float, z: float) -> float:
	var g := WD.h0(x, z)
	var gx := floori((x + WD.HALF) / 16.0); var gz := floori((z + WD.HALF) / 16.0)
	if gx >= 0 and gz >= 0 and gx < NV and gz < NV and not niveaux.is_empty():
		var lvl := niveaux[gz * NV + gx]
		if lvl > -999.0 and g < lvl - 0.15: return lvl
	if g < WD.SEA: return WD.SEA
	return -1000.0

## la rivière la plus proche de (x, z) : distance au bord, demi-largeur, pente (1e9 s'il n'y en a pas)
func riviere_proche(x: float, z: float, rmax := 140.0) -> Vector3:
	var best := Vector3(1e9, 0.0, 0.0)
	var n := int(ceilf(rmax / 32.0))
	var c0 := Vector2i(floori(x / 32.0), floori(z / 32.0))
	for dz in range(-n, n + 1):
		for dx in range(-n, n + 1):
			var kc := c0 + Vector2i(dx, dz)
			if not riv_cases.has(kc): continue
			for i in (riv_cases[kc] as PackedInt32Array):
				var px := riv_pts[i * 4]; var pz := riv_pts[i * 4 + 1]
				var d := maxf(Vector2(px - x, pz - z).length() - riv_pts[i * 4 + 2], 0.0)
				if d < best.x: best = Vector3(d, riv_pts[i * 4 + 2], riv_pts[i * 4 + 3])
	return best

## distance au lac le plus proche (cases de 16 m), jusqu'à rmax
func lac_proche(x: float, z: float, rmax := 128.0) -> float:
	var gx := floori((x + WD.HALF) / 16.0); var gz := floori((z + WD.HALF) / 16.0)
	var n := int(rmax / 16.0)
	var best := 1e9
	for dz in range(-n, n + 1, 2):
		for dx in range(-n, n + 1, 2):
			if lake_cells.has(Vector2i(gx + dx, gz + dz)):
				best = minf(best, Vector2(dx, dz).length() * 16.0)
	return best

## les pieds de chutes d'eau les plus proches
func chutes_proches(p: Vector3, rmax: float, n: int) -> Array:
	var res := []
	for q in chutes_pos:
		var d := q.distance_to(p)
		if d < rmax: res.append([d, q])
	res.sort_custom(func(a, b): return a[0] < b[0])
	var out := []
	for k in mini(n, res.size()): out.append(res[k][1])
	return out
