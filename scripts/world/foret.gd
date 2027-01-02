class_name Foret extends Node3D
## Les arbres de Fiora. Une carte (une case de 6 m, un octet) dit quel arbre pousse où.
## Près de la caméra : de vrais maillages (deux niveaux de détail) posés ici, avec des troncs
## solides autour du joueur. Plus loin : des imposteurs posés par la carte graphique, jusqu'à
## l'horizon. Les niveaux se relaient par un tramage, sans saut.
## La place d'un arbre dans sa case, sa taille, son orientation et sa nuance viennent d'un
## hachage entier identique ici et dans les shaders (WD._hash = hash2).

const CASE := 6.0
const NC := 5462
const TAILLES := 7
const TM := 48.0          # carreau des arbres proches : 8 x 8 cases
const TI := 96.0          # carreau des imposteurs proches : 16 x 16 cases
const TF := 384.0         # carreau des imposteurs lointains : 64 x 64 cases
const RELAIS := 610.0     # imposteurs proches → lointains (même image, seules les ombres changent)
const FONDU := 8.0
## selon la qualité : fin du niveau 0, fin du niveau 1 (début des imposteurs), fin des imposteurs
const QUAL := [[18.0, 50.0, 1300.0], [26.0, 70.0, 2000.0], [35.0, 100.0, 3000.0], [48.0, 130.0, 4500.0]]

## espèces, dans l'ordre de la carte des arbres (tools/gen/foret.py)
const ESPECES := [
	{"nom": "chene", "ecorce": "chene", "ev": 0.5, "feuilles": "chene", "teinte": Color(0.74, 0.8, 0.62)},
	{"nom": "hetre", "ecorce": "hetre", "ev": 1.0, "feuilles": "hetre", "teinte": Color(0.8, 0.9, 0.72)},
	{"nom": "bouleau", "ecorce": "bouleau", "ev": 1.0, "feuilles": "bouleau", "teinte": Color(0.92, 0.98, 0.82)},
	{"nom": "pin", "ecorce": "pin", "ecorce2": "pin2", "haut2": 0.55, "ev": 1.0, "feuilles": "pin", "teinte": Color(0.7, 0.8, 0.64), "neige": 1.0},
	{"nom": "sapin", "ecorce": "sapin", "ev": 1.0, "feuilles": "pin", "teinte": Color(0.46, 0.6, 0.5), "neige": 1.0},
	{"nom": "palmier", "ecorce": "palmier", "ev": 1.0, "feuilles": "palmier", "teinte": Color(0.95, 1.0, 0.9), "souple": 1.8, "trans": 0.6},
	{"nom": "acacia", "ecorce": "acacia", "ev": 1.0, "feuilles": "acacia", "teinte": Color(0.92, 0.95, 0.8)},
	{"nom": "tropical", "ecorce": "tropical", "ev": 1.0, "feuilles": "tropical", "teinte": Color(0.85, 0.95, 0.8)},
]

static var mode_test := 7        # essais : 1 maillages, 2 imposteurs proches, 4 imposteurs lointains
static var carte := PackedByteArray()
static var meta := {}
static var premiere := PackedInt32Array()
static var troncs := PackedFloat32Array()      # rayon du tronc de chaque variante (m, avant échelle)

var quality := 2
var meshes := []          # [variante] = [niveau 0, niveau 1]
var mat_imp_pres: ShaderMaterial
var mat_imp_loin: ShaderMaterial
var mm_pres: MultiMesh
var mm_loin: MultiMesh
var proches := {}         # carreau 48 m -> {"arbres", "l0": [], "l1": []}
var imp_pres := {}
var imp_loin := {}
var pool_pres := []
var pool_loin := []
var corps := {}           # carreau 48 m -> StaticBody3D
var libres: ArbresLibres  # les arbres des villes, posés un par un
var cache := {}           # carreau 48 m -> liste d'arbres
var last_c := Vector2(1e9, 1e9)
var last_p := Vector2(1e9, 1e9)

static func load_data() -> void:
	if not carte.is_empty(): return
	carte = FileAccess.get_file_as_bytes("res://assets/monde/arbres.u8")
	meta = JSON.parse_string(FileAccess.get_file_as_string("res://assets/arbres/arbres.json"))
	premiere = PackedInt32Array()
	for e in meta.especes: premiere.append(int(e.premiere))
	troncs = PackedFloat32Array()
	for v in meta.variantes: troncs.append(float(v.tronc))

## matériaux d'une espèce : [écorce, feuillage] (shader du jeu ou de la cuisson des imposteurs)
static func materiaux(e: Dictionary, sh: Shader, commun: Dictionary) -> Array:
	var out := []
	for feuil in [false, true]:
		var m := ShaderMaterial.new(); m.shader = sh
		for k in commun: m.set_shader_parameter(k, commun[k])
		m.set_shader_parameter("feuillage", feuil)
		if feuil:
			m.set_shader_parameter("tex_albedo", load("res://assets/arbres/feuilles_%s.png" % e.feuilles))
			m.set_shader_parameter("teinte", e.teinte)
		else:
			m.set_shader_parameter("tex_albedo", load("res://assets/arbres/ecorce_%s.png" % e.ecorce))
			m.set_shader_parameter("tex_normal", load("res://assets/arbres/ecorce_%s_n.png" % e.ecorce))
			if e.has("ecorce2"):
				m.set_shader_parameter("tex_albedo2", load("res://assets/arbres/ecorce_%s.png" % e.ecorce2))
				m.set_shader_parameter("haut2", e.haut2)
			m.set_shader_parameter("ecorce_v", e.ev)
		m.set_shader_parameter("neige_ok", e.get("neige", 0.0))
		m.set_shader_parameter("souplesse", e.get("souple", 1.0))
		m.set_shader_parameter("translucide", e.get("trans", 0.5))
		out.append(m)
	return out

## maillages des variantes avec les matériaux de leur espèce
static func charger_maillages(sh: Shader, commun: Dictionary) -> Array:
	load_data()
	var mats := []
	for e in ESPECES: mats.append(materiaux(e, sh, commun))
	var out := []
	for v in meta.variantes:
		var pair := []
		for l in 2:
			var m: ArrayMesh = load("res://assets/arbres/%s_l%d.res" % [v.nom, l]).duplicate()
			var ms: Array = mats[int(v.espece)]
			m.surface_set_material(0, ms[0])
			m.surface_set_material(1, ms[1])
			pair.append(m)
		out.append(pair)
	return out

func setup(terrain_mat: ShaderMaterial, q: int) -> void:
	quality = q
	load_data()
	var commun := {}
	for k in ["hmap", "rug", "hmin", "hrange", "ctl1", "bruit", "routes"]:
		commun[k] = terrain_mat.get_shader_parameter(k)
	meshes = charger_maillages(load("res://shaders/arbre.gdshader"), commun)
	# imposteurs
	var img := Image.create_from_data(NC, NC, false, Image.FORMAT_R8, carte)
	var tex_carte := ImageTexture.create_from_image(img)
	var vinfo := PackedVector4Array()
	for v in meta.variantes:
		vinfo.append(Vector4(v.centre[0], v.centre[1], v.centre[2], v.rayon))
	while vinfo.size() < 24: vinfo.append(Vector4(0, 0, 0, 1))
	var cb := PackedFloat32Array()
	for v in meta.variantes: cb.append(float(v.base_couronne))
	while cb.size() < 24: cb.append(0.0)
	var neige := PackedFloat32Array()
	for e in ESPECES: neige.append(e.get("neige", 0.0))
	var imp_sh: Shader = load("res://shaders/imposteur.gdshader")
	for k in 2:
		var m := ShaderMaterial.new(); m.shader = imp_sh
		for c in commun: m.set_shader_parameter(c, commun[c])
		m.set_shader_parameter("carte_arbres", tex_carte)
		m.set_shader_parameter("atlas_couleur", load("res://assets/arbres/imposteurs_couleur.png"))
		m.set_shader_parameter("atlas_normale", load("res://assets/arbres/imposteurs_normale.png"))
		m.set_shader_parameter("variantes", vinfo)
		m.set_shader_parameter("couronne", cb)
		m.set_shader_parameter("premiere", premiere)
		m.set_shader_parameter("neige_esp", neige)
		m.set_shader_parameter("sol_detail", 1.0 if k == 0 else 0.0)
		if k == 0: mat_imp_pres = m
		else: mat_imp_loin = m
	mm_pres = _grille(int(TI / CASE))
	mm_loin = _grille(int(TF / CASE))
	libres = ArbresLibres.new(); libres.name = "Libres"; libres.setup(self); add_child(libres)

func _grille(n: int) -> MultiMesh:
	var q := QuadMesh.new(); q.size = Vector2.ONE
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = q
	mm.instance_count = n * n
	for j in n:
		for i in n:
			mm.set_instance_transform(j * n + i, Transform3D(Basis.IDENTITY, Vector3((i + 0.5) * CASE, 0.0, (j + 0.5) * CASE)))
	return mm

func set_quality(q: int) -> void:
	quality = clampi(q, 0, 3)
	for k in proches.keys(): _free_tile(k)
	for d in [imp_pres, imp_loin]:
		for k in d.keys():
			var mi: MultiMeshInstance3D = d[k]
			mi.queue_free()
		d.clear()
	pool_pres.clear(); pool_loin.clear()
	last_c = Vector2(1e9, 1e9)

# ---------------------------------------------------------------- arbres d'une case / d'un carreau
## arbre de la case (ci, cj) : [variante, x, z, échelle, orientation] ou [] s'il n'y en a pas
static func arbre(ci: int, cj: int) -> Array:
	if ci < 0 or cj < 0 or ci >= NC or cj >= NC: return []
	var code := carte[cj * NC + ci]
	if code == 0: return []
	var k := code - 1
	var sz := k % TAILLES
	k /= TAILLES
	var vr := k % 4
	var esp := k / 4
	var x := -WD.HALF + (ci + 0.5) * CASE + WD._hash(ci + 1013, cj + 77) * 0.42 * CASE
	var z := -WD.HALF + (cj + 0.5) * CASE + WD._hash(ci - 311, cj + 2203) * 0.42 * CASE
	var sc := 0.62 + 0.1 * sz + 0.05 * WD._hash(ci + 3, cj + 1)
	var yaw := WD._hash(ci + 57, cj - 991) * PI
	return [premiere[esp] + vr, x, z, sc, yaw]

func _arbres(key: Vector2i) -> Array:
	if cache.has(key): return cache[key]
	var out := []
	var n := int(TM / CASE)
	for j in n:
		for i in n:
			var a := arbre(key.x * n + i, key.y * n + j)
			if a.is_empty(): continue
			var y := WD.h0(a[1], a[2])
			var b := Basis(Vector3.UP, a[4]).scaled(Vector3.ONE * a[3])
			out.append([a[0], Transform3D(b, Vector3(a[1], y - 0.15, a[2])), a[3], j * n + i])
	if cache.size() > 600: cache.clear()
	cache[key] = out
	return out

## y a-t-il la place pour un disque de rayon r (pas de tronc) ?
static func libre(x: float, z: float, r: float) -> bool:
	if carte.is_empty(): return true
	var ci := floori((x + WD.HALF) / CASE); var cj := floori((z + WD.HALF) / CASE)
	for dj in range(-1, 2):
		for di in range(-1, 2):
			var a := arbre(ci + di, cj + dj)
			if a.is_empty(): continue
			var rt: float = troncs[a[0]] * a[3]
			if Vector2(a[1] - x, a[2] - z).length() < r + rt: return false
	return true

# ---------------------------------------------------------------- suivi de la caméra
func update_view(cam: Vector3) -> void:
	var c2 := Vector2(cam.x, cam.z)
	if c2.distance_to(last_c) < 4.0: return
	last_c = c2
	var q: Array = QUAL[quality]
	if mode_test & 1: _proches(c2, q)
	if mode_test & 6: _imposteurs(c2, q)
	if libres: libres.maj(c2, quality)

func _tile_rect(key: Vector2i, T: float) -> Rect2:
	return Rect2(-WD.HALF + key.x * T, -WD.HALF + key.y * T, T, T)

func _dist(r: Rect2, p: Vector2) -> Vector2:
	var nx := clampf(p.x, r.position.x, r.end.x); var nz := clampf(p.y, r.position.y, r.end.y)
	var near := Vector2(nx, nz).distance_to(p)
	var fx := maxf(absf(p.x - r.position.x), absf(p.x - r.end.x)); var fz := maxf(absf(p.y - r.position.y), absf(p.y - r.end.y))
	return Vector2(near, Vector2(fx, fz).length())

func _keys(c2: Vector2, T: float, rmin: float, rmax: float) -> Array:
	var out := []
	for j in range(floori((c2.y + WD.HALF - rmax) / T), floori((c2.y + WD.HALF + rmax) / T) + 1):
		for i in range(floori((c2.x + WD.HALF - rmax) / T), floori((c2.x + WD.HALF + rmax) / T) + 1):
			var k := Vector2i(i, j)
			var d := _dist(_tile_rect(k, T), c2)
			if d.x <= rmax and d.y >= rmin: out.append(k)
	return out

func _proches(c2: Vector2, q: Array) -> void:
	var s1: float = q[0] - FONDU * 0.5      # niveau 0 → niveau 1
	var e0: float = q[0] + FONDU * 0.5
	var s2: float = q[1] - FONDU * 0.5      # niveau 1 → imposteurs
	var e1: float = q[1] + FONDU * 0.5
	var M := 7.0                            # marge : la caméra peut bouger de 4 m entre deux mises à jour
	var want := {}
	for k in _keys(c2, TM, 0.0, e1 + M): want[k] = true
	for k in proches.keys():
		if not want.has(k): _free_tile(k)
	for k in want:
		if not proches.has(k): proches[k] = {"l0": [], "l1": [], "m0": 0, "m1": 0}
		var t: Dictionary = proches[k]
		# chaque arbre n'est dessiné qu'au niveau de détail de sa distance (+ marge)
		var m0 := 0
		var m1 := 0
		for a in _arbres(k):
			var o: Vector3 = (a[1] as Transform3D).origin
			var d := Vector2(o.x, o.z).distance_to(c2)
			if d <= e0 + M: m0 |= 1 << int(a[3])
			if d >= s1 - M and d <= e1 + M: m1 |= 1 << int(a[3])
		if m0 != int(t.m0): _build(k, t, 0, m0, Vector4(-1.0, 0.0, s1, e0))
		if m1 != int(t.m1): _build(k, t, 1, m1, Vector4(s1, e0, s2, e1))

func _build(key: Vector2i, t: Dictionary, lod: int, mask: int, band: Vector4) -> void:
	var lst: Array = t["l%d" % lod]
	for mi in lst: (mi as Node).queue_free()
	lst.clear()
	t["m%d" % lod] = mask
	if mask == 0: return
	var groups := {}
	for a in _arbres(key):
		if (mask >> int(a[3])) & 1 == 0: continue
		if not groups.has(a[0]): groups[a[0]] = []
		groups[a[0]].append(a[1])
	for gv in groups:
		var arr: Array = groups[gv]
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = meshes[gv][lod]
		mm.instance_count = arr.size()
		for i in arr.size(): mm.set_instance_transform(i, arr[i])
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		mi.set_instance_shader_parameter("bande", band)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		add_child(mi)
		lst.append(mi)

func _free_tile(k: Vector2i) -> void:
	if not proches.has(k): return
	var t: Dictionary = proches[k]
	for l in ["l0", "l1"]:
		for mi in t[l]: (mi as Node).queue_free()
	proches.erase(k)

func _imposteurs(c2: Vector2, q: Array) -> void:
	var s: float = q[1] - FONDU * 0.5
	var e: float = q[1] + FONDU * 0.5
	var far: float = q[2]
	if mode_test & 2: _imp_ring(c2, TI, s - 30.0, RELAIS + 30.0, imp_pres, pool_pres, mm_pres, mat_imp_pres, Vector4(s, e, RELAIS, RELAIS + 0.01), true)
	if mode_test & 4: _imp_ring(c2, TF, RELAIS - 30.0, far, imp_loin, pool_loin, mm_loin, mat_imp_loin, Vector4(RELAIS, RELAIS + 0.01, far * 0.86, far), false)

func _imp_ring(c2: Vector2, T: float, rmin: float, rmax: float, live: Dictionary, pool: Array, mm: MultiMesh, mat: ShaderMaterial, band: Vector4, shadow: bool) -> void:
	var want := {}
	for k in _keys(c2, T, rmin, rmax): want[k] = true
	for k in live.keys():
		if not want.has(k):
			var mi: MultiMeshInstance3D = live[k]
			mi.visible = false; pool.append(mi); live.erase(k)
	for k in want:
		if live.has(k): continue
		var mi: MultiMeshInstance3D
		if pool.is_empty():
			mi = MultiMeshInstance3D.new(); mi.multimesh = mm; mi.material_override = mat
			mi.custom_aabb = AABB(Vector3(-40.0, -300.0, -40.0), Vector3(T + 80.0, 3300.0, T + 80.0))
			add_child(mi)
		else:
			mi = pool.pop_back()
		var r := _tile_rect(k, T)
		mi.position = Vector3(r.position.x, 0.0, r.position.y)
		mi.set_instance_shader_parameter("bande", band)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadow and _dist(r, c2).x < 300.0 else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.visible = true
		live[k] = mi

# ---------------------------------------------------------------- troncs solides autour du joueur
func update_physics(p: Vector3) -> void:
	var p2 := Vector2(p.x, p.z)
	if p2.distance_to(last_p) < 3.0: return
	last_p = p2
	var want := {}
	for k in _keys(p2, TM, 0.0, 40.0): want[k] = true
	for k in corps.keys():
		if not want.has(k):
			(corps[k] as Node).queue_free(); corps.erase(k)
	for k in want:
		if corps.has(k): continue
		var body := StaticBody3D.new()
		for a in _arbres(k):
			var tr: Transform3D = a[1]
			var r: float = troncs[a[0]] * a[2] * 0.85
			var cs := CollisionShape3D.new()
			var cyl := CylinderShape3D.new(); cyl.radius = maxf(r, 0.08); cyl.height = 8.0
			cs.shape = cyl
			cs.position = tr.origin + Vector3(0.0, 3.5, 0.0)
			body.add_child(cs)
		add_child(body)
		corps[k] = body
