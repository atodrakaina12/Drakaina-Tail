extends Interieur
class_name LieuSecret
## Une grotte cachée (3.3). Neuf ambiances. Au fond, un grand trésor derrière une barrière de lumière : il faut
## toucher les trois pierres runiques, dispersées dans la grotte, pour l'abaisser. Deux petits coffres en plus.

const GROTTES := {
	"cristal": {"n": "Grotte aux cristaux", "mur": "g_roche#4a4658", "sol": "g_galets#57525f", "lum": Color(0.45, 0.65, 1.0), "lum2": Color(0.85, 0.4, 1.0), "amb": Color(0.1, 0.1, 0.18), "eau": true},
	"jardin": {"n": "Jardin sous la montagne", "mur": "g_mousse#4c5a3c", "sol": "g_herbe#5d7a38", "lum": Color(0.8, 1.0, 0.82), "lum2": Color(1.0, 0.82, 0.55), "amb": Color(0.13, 0.18, 0.13), "eau": true},
	"dragon": {"n": "Repaire du dragon endormi", "mur": "g_falaise#6e4c38", "sol": "g_sol#6b5242", "lum": Color(1.0, 0.7, 0.3), "lum2": Color(1.0, 0.45, 0.2), "amb": Color(0.16, 0.12, 0.08), "eau": false},
	"biblio": {"n": "Bibliothèque engloutie", "mur": "g_mousse#4a5450", "sol": "wall_stone#6e6a60", "lum": Color(0.5, 0.9, 1.0), "lum2": Color(1.0, 0.8, 0.5), "amb": Color(0.11, 0.14, 0.17), "eau": true},
	"pirate": {"n": "Crique des contrebandiers", "mur": "g_roche#665848", "sol": "g_sable#b39a72", "lum": Color(1.0, 0.75, 0.45), "lum2": Color(0.35, 0.8, 0.9), "amb": Color(0.13, 0.13, 0.13), "eau": true},
	"roi": {"n": "Tombe du roi oublié", "mur": "g_falaise#5a5048", "sol": "wall_stone#857a68", "lum": Color(1.0, 0.8, 0.5), "lum2": Color(0.4, 0.6, 1.0), "amb": Color(0.11, 0.1, 0.11), "eau": false},
	"feu": {"n": "Cœur de braise", "mur": "g_basalte#2c2624", "sol": "g_basalte#35302d", "lum": Color(1.0, 0.45, 0.15), "lum2": Color(1.0, 0.7, 0.3), "amb": Color(0.3, 0.17, 0.12), "eau": false},
	"lune": {"n": "Sanctuaire de la lune", "mur": "g_roche#3e4458", "sol": "wall_stone#8088a0", "lum": Color(0.7, 0.8, 1.0), "lum2": Color(0.55, 0.5, 1.0), "amb": Color(0.1, 0.11, 0.2), "eau": true},
	"glace": {"n": "Palais de givre", "mur": "g_neige#9fb8cf", "sol": "g_neige#c6d4e2", "lum": Color(0.6, 0.85, 1.0), "lum2": Color(0.8, 0.9, 1.0), "amb": Color(0.17, 0.2, 0.26), "eau": false}}

var theme := "cristal"
var rx := 12.0
var rz := 15.0
var ht := 8.0
var grand := 0                # l'indice du grand coffre
var verrou := 0               # ce coffre ne s'ouvre pas tant que la barrière tient (-1 : plus rien)
var runes := 0
var _barriere: MeshInstance3D
var _barriere_c: StaticBody3D
var _cercles := []            # [Vector2, rayon] : places prises
var _bruit := FastNoiseLite.new()
var _mare := Vector3.ZERO     # x, z, rayon
signal rune_touchee(n: int)
signal barriere_tombee

func petit() -> bool: return false

func construire(d: Dictionary, o: Vector3) -> void:
	def = d; origine = o; genre = "secret"; theme = String(d.theme_secret); nuit = 0.0
	_rng.seed = hash(String(d.id)); _bruit.seed = int(_rng.randi() % 100000); _bruit.frequency = 0.11; _bruit.fractal_octaves = 4
	global_position = o
	corps_i = StaticBody3D.new(); corps_i.name = "Murs"; corps_i.set_meta("sol", "pierre"); add_child(corps_i)
	var T: Dictionary = GROTTES[theme]
	rx = _rng.randf_range(10.5, 11.8); rz = _rng.randf_range(13.5, 15.0); ht = _rng.randf_range(6.8, 8.0)
	if bool(T.eau): _mare = Vector3(rx * 0.5 * (1.0 if _rng.randf() < 0.5 else -1.0), rz * 0.08, _rng.randf_range(3.0, 3.5))
	_grotte(String(T.mur), String(T.sol))
	# l'entrée, le chemin et le fond restent libres
	depart = origine + Vector3(0, 0.25, rz - 3.2); regard = Vector3(0, 0, -1)
	_prendre(Vector2(0, rz - 2.0), 2.4)
	for k in 6: _prendre(Vector2(0, rz - 4.0 - k * 2.4), 1.0)
	_prendre(Vector2(0, -rz + 4.6), 3.6)
	if _mare.z > 0.0: _prendre(Vector2(_mare.x, _mare.y), _mare.z + 0.4)
	_sortie_lumiere()
	_tresor()
	_runes()
	var m := -1.0 if _mare.x < 0.0 else 1.0        # du côté de la mare
	_coffre_secret(Vector2(-m * rx * 0.62, rz * 0.13)); _coffre_secret(Vector2(m * rx * 0.5, -rz * 0.42))
	_decorer(T)
	_finir_matieres(); _finir_flammes(); _eclairer_gens()
	_poussieres(T.lum)
	ambiance = (T.amb as Color) * 1.9

func _prendre(c: Vector2, r: float) -> void: _cercles.append([c, r])
func _sol_y(x: float, z: float) -> float:
	var y := 0.16 * _bruit.get_noise_2d(x * 2.2, z * 2.2)
	if _mare.z > 0.0:
		var d := Vector2(x - _mare.x, z - _mare.y).length()
		y -= 0.75 * (1.0 - smoothstep(_mare.z * 0.45, _mare.z, d))
	return y * clampf((Vector2(x, z + rz - 4.6).length() - 2.0) * 0.5, 0.0, 1.0)

func _paroi(a: float, t: float) -> Vector3:
	# t : 0 au sol, 1 au sommet ; des bosses, des replis, un plafond irrégulier
	var r := pow(cos(t * PI * 0.5), 0.55); var y := ht * sin(t * PI * 0.5)
	var c := Vector3(cos(a) * 9.0, t * 11.0, sin(a) * 9.0)
	var n := _bruit.get_noise_3dv(c) * 0.34 + _bruit.get_noise_3dv(c * 2.9) * 0.12
	# ni l'entrée ni le fond ne se resserrent
	n = clampf(n * (1.0 - t * t * t) * lerpf(0.3, 1.0, smoothstep(0.1, 0.55, absf(cos(a)))), -0.2, 0.3)
	return Vector3(cos(a) * rx * r * (1.0 + n), y * (1.0 + 0.4 * _bruit.get_noise_3dv(c * 1.3 + Vector3(40, 0, 0)) * (1.0 - t * t)) - 0.7, sin(a) * rz * r * (1.0 + n))

func _maille(pts: Array, na: int, nb: int, mt: String, dedans: Vector3) -> void:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for p: Vector3 in pts: st.add_vertex(p)
	# le même sens pour toute la surface (celui de la majorité) : pas de facette retournée dans les replis
	var vote := 0
	for j in nb:
		var k0 := j * (na + 1) + na / 3; var p0: Vector3 = pts[k0]
		var n := ((pts[k0 + na + 1] as Vector3) - p0).cross((pts[k0 + 1] as Vector3) - p0)
		vote += 1 if n.dot((dedans - p0) if dedans != Vector3.UP else Vector3.UP) > 0.0 else -1
	for j in nb:
		for i in na:
			var a := j * (na + 1) + i; var b := a + 1; var c := a + na + 1; var e := c + 1
			for v: int in ([a, b, c, b, e, c] if vote > 0 else [a, c, b, b, c, e]): st.add_index(v)
	st.generate_normals()
	var m := st.commit()
	var mi := MeshInstance3D.new(); mi.mesh = m
	var mat_t: StandardMaterial3D = matiere(mt).duplicate()
	mat_t.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS; mat_t.uv1_triplanar = true; mat_t.uv1_world_triplanar = true; mat_t.uv1_triplanar_sharpness = 3.0
	mat_t.uv1_scale = Vector3.ONE * mat_t.uv1_scale.x
	mi.material_override = mat_t; add_child(mi)
	var cs := CollisionShape3D.new(); var cf := m.create_trimesh_shape(); cf.backface_collision = true; cs.shape = cf; corps_i.add_child(cs)

func _grotte(mur: String, sol: String) -> void:
	var na := 96; var nb := 28; var pts := []
	for j in nb + 1:
		for i in na + 1: pts.append(_paroi(TAU * float(i % na) / na, float(j) / nb))
	_maille(pts, na, nb, mur, Vector3(0, ht * 0.4, 0))
	var gx := 46; var gz := 58; pts = []
	for j in gz + 1:
		for i in gx + 1:
			var x := lerpf(-rx * 1.45, rx * 1.45, float(i) / gx); var z := lerpf(-rz * 1.45, rz * 1.45, float(j) / gz)
			pts.append(Vector3(x, _sol_y(x, z), z))
	_maille(pts, gx, gz, sol, Vector3.UP)
	if _mare.z > 0.0:
		var q := MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = Vector2.ONE * _mare.z * 2.3; q.mesh = pm
		var w := StandardMaterial3D.new(); w.albedo_color = Color(0.03, 0.16, 0.18, 0.72); w.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; w.roughness = 0.04; w.metallic_specular = 0.9
		w.normal_enabled = true; w.normal_texture = load("res://assets/tex/water_nrm.png"); w.normal_scale = 0.25; w.uv1_scale = Vector3(3, 3, 1)
		q.material_override = w; q.position = Vector3(_mare.x, -0.24, _mare.y); add_child(q)

## un endroit libre, à l'intérieur de la grotte : bord = au pied des parois
func _trouver(r: float, bord: bool) -> Vector3:
	for k in 50:
		var a := _rng.randf() * TAU
		var q := _rng.randf_range(0.72, 0.86) if bord else sqrt(_rng.randf()) * 0.7
		var p := Vector2(cos(a) * rx * q, sin(a) * rz * q)
		if bord:
			# le long de la paroi, sans y entrer
			var w := _paroi(a, 0.16); p = Vector2(w.x, w.z) * (1.0 - (r * 0.75) / maxf(Vector2(w.x, w.z).length(), 1.0))
		var ok := true
		for c in _cercles: if p.distance_to(c[0]) < float(c[1]) + r: ok = false; break
		if ok:
			_prendre(p, r)
			return Vector3(p.x, _sol_y(p.x, p.y), p.y)
	return Vector3.INF

func _mettre(nom: String, nb: int, e0: float, e1: float, bord := true, solide := true, lueur = null, teinte = null) -> void:
	if lueur == null and nb > 2: nb = int(nb * 1.6)
	for k in nb:
		var e := _rng.randf_range(e0, e1); var t := boite("secrets/" + nom).size * e
		var r := maxf(t.x, t.z) * 0.5
		var p := _trouver(r, bord)
		if p == Vector3.INF: continue
		var n := _poser("secrets/" + nom, p - Vector3(0, 0.05, 0), _rng.randf() * TAU, e, solide, teinte)
		if n == null: continue
		if lueur != null:
			_briller(n, lueur)
			if _lum.size() < 12: _lumiere(p + Vector3(0, minf(t.y * 0.7 + 0.4, 3.0), 0), lueur, 1.5, 5.5)

## une matière qui luit d'elle-même
func _briller(n: Node, c: Color, f := 0.28) -> void:
	for mi: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		for i in mi.mesh.get_surface_count():
			var b := mi.get_active_material(i) as BaseMaterial3D
			if b == null: continue
			var q := b.duplicate() as BaseMaterial3D; q.emission_enabled = true; q.emission = c * b.albedo_color; q.emission_energy_multiplier = f
			if b.albedo_texture: q.emission_texture = b.albedo_texture; q.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY; q.emission = c
			mi.set_surface_override_material(i, q)

func _decorer(T: Dictionary) -> void:
	var l: Color = T.lum; var l2: Color = T.lum2
	_lumiere(Vector3(0, ht * 0.55, 1.0), l, 6.0, rz * 1.7, true); _lumiere(Vector3(0, 3.0, -rz + 5.5), l2, 4.5, 11.0)
	for sg: float in [-1.0, 1.0]: _lumiere(Vector3(sg * rx * 0.55, 2.6, rz * 0.15), l2 if sg > 0.0 else l, 3.0, 10.0)
	match theme:
		"cristal":
			_mettre("cristal", 7, 1.50, 3.25, true, true, l); _mettre("geode", 3, 1.50, 2.38, true, true, l2); _mettre("dalle", 3, 0.8, 1.3, false, false, l2)
			_mettre("stalagmite", 7, 0.62, 1.38); _mettre("cristal2", 12, 1.0, 2.5, false, false, l); _mettre("minerai", 2, 0.8, 1.2)
		"jardin":
			_mettre("cerisier", 2, 0.8, 1.0, true, false); _mettre("champi", 4, 0.35, 0.6, true, false, l); _mettre("champi_geant", 5, 1.00, 1.88, true, true, l)
			_mettre("fougere", 9, 0.88, 1.38, true, false); _mettre("fougere2", 9, 1.00, 1.62, false, false); _mettre("coussin_mousse", 3, 0.3, 0.45, true, false); _mettre("champis", 8, 1.00, 2.00, false, false, l)
			_mettre("lanterne_pierre", 3, 1.25, 1.38, false, true, l2); _mettre("rocher_mousse", 4, 0.7, 1.1); _mettre("cerf", 1, 0.95, 0.95, false, true, Color(0.6, 1.0, 0.9)); _nenuphars(4)
		"dragon":
			_poser("secrets/squelette", Vector3(-rx * 0.42, _sol_y(-rx * 0.42, -1.0), -1.0), 0.5, 1.15); _prendre(Vector2(-rx * 0.42, -1.0), 3.6)
			_mettre("tas_or", 3, 0.45, 0.75, true, false); _mettre("pieces", 10, 1.5, 2.5, false, false); _mettre("lingots", 8, 1.2, 1.8, false, false)
			_mettre("oeuf", 2, 1.62, 2.00, true, true, Color(0.5, 0.8, 1.0)); _mettre("oeuf2", 2, 1.62, 2.00, true, true, Color(0.9, 0.35, 1.0)); _mettre("os", 5, 0.9, 1.3, false, false)
			_mettre("stalagmite", 8, 0.62, 1.25); _mettre("brasero", 4, 1.0, 1.1, true, true, l); _mettre("rocher", 3, 1.12, 1.75)
		"biblio":
			for k in 6:
				var q := _trouver(0.9, true)
				if q != Vector3.INF: _poser("biblio", q, atan2(-q.x, -q.z), 1.3); nb_meubles += 1
			_mettre("fougere", 6, 0.75, 1.12, true, false); _mettre("lanterne_esprit", 6, 1.4, 1.8, false, false, l); _mettre("coussin_mousse", 2, 0.25, 0.35, true, false)
			for k in 4:
				var q := _trouver(0.5, false)
				if q != Vector3.INF: _poser("lutrin" if k < 2 else "grimoire", q, _rng.randf() * TAU, 1.0 if k < 2 else 1.4, k < 2)
			_mettre("champis", 5, 1.00, 1.62, true, false, l); _nenuphars(3)
		"pirate":
			_poser("secrets/chaloupe", Vector3(_mare.x, -0.45, _mare.y), 0.5, 0.8); _mettre("cargaison", 3, 0.9, 1.1)
			for nom in ["tonneau", "caisse", "caisse2", "tonneau2", "sac", "jarre", "tonneau", "caisse", "ancre", "barre", "caisse2"]:
				var t := boite(nom).size; var q := _trouver(maxf(t.x, t.z) * 0.5, true)
				if q != Vector3.INF: _poser(nom, q, atan2(-q.x, -q.z))
			_mettre("brasero", 3, 1.0, 1.0, true, true, l); _mettre("pieces", 8, 1.3, 2.2, false, false); _mettre("os", 3, 0.9, 1.1, true, false); _mettre("rocher", 4, 1.12, 1.88); _mettre("stalagmite", 4, 0.62, 1.12)
		"roi":
			var g := Vector3(rx * 0.45, 0, 0.5); _poser("gisant", g, PI * 0.5, 1.2); _prendre(Vector2(g.x, g.z), 1.7)
			_poser("tombeau", Vector3(-rx * 0.45, 0, 0.5), PI * 0.5, 1.0); _prendre(Vector2(-rx * 0.45, 0.5), 1.6)
			for k in 6:
				var q := _trouver(0.6, true)
				if q != Vector3.INF: _poser("statue" if k < 4 else "armure", q, atan2(-q.x, -q.z), 1.3)
			_mettre("brasero", 5, 1.0, 1.1, true, true, l); _mettre("lion", 2, 1.75, 1.88); _mettre("os", 4, 0.9, 1.2, false, false); _mettre("pieces", 5, 1.3, 2.0, false, false)
		"feu":
			for k in 5:
				var q := _trouver(1.9, k < 3)
				if q == Vector3.INF: continue
				var m := MeshInstance3D.new(); var cy := CylinderMesh.new(); cy.top_radius = _rng.randf_range(1.2, 1.9); cy.bottom_radius = cy.top_radius + 0.2; cy.height = 0.12; cy.radial_segments = 24; m.mesh = cy
				var sm := ShaderMaterial.new(); sm.shader = load("res://shaders/lave.gdshader"); m.material_override = sm; m.position = q + Vector3(0, 0.06, 0); add_child(m)
				_lumiere(q + Vector3(0, 1.0, 0), l, 3.0, 7.0)
				for j in 7:
					var a := TAU * j / 7.0; _poser("secrets/rocher_basalte", q + Vector3(cos(a), 0, sin(a)) * (cy.top_radius + 0.15) - Vector3(0, 0.15, 0), a, _rng.randf_range(0.5, 0.9), false)
			_mettre("lave_roche", 5, 1.00, 1.75); _mettre("rocher_basalte", 7, 1.25, 2.50); _mettre("stalagmite", 6, 0.75, 1.38, true, true, null, Color(0.35, 0.3, 0.3)); _mettre("oeuf2", 1, 2.25, 2.25, true, true, l); _mettre("minerai", 3, 0.9, 1.2)
		"lune":
			var d := MeshInstance3D.new(); var s := SphereMesh.new(); s.radius = 1.3; s.height = 2.6; d.mesh = s
			var em := StandardMaterial3D.new(); em.albedo_color = Color(0.8, 0.85, 1.0); em.emission_enabled = true; em.emission = Color(0.75, 0.82, 1.0); em.emission_energy_multiplier = 1.6
			em.emission_energy_multiplier = 1.1; d.material_override = em; d.position = Vector3(0, ht * 0.62, -rz * 0.4); add_child(d)
			_mettre("lanterne_pierre", 8, 1.38, 1.62, true, true, l); _mettre("lion", 2, 1.62, 1.62); _mettre("cerf", 1, 1.0, 1.0, false, true, l); _mettre("dalle", 4, 0.9, 1.4, false, false, l2); _mettre("cristal", 3, 1.12, 1.88, true, true, l2)
			_mettre("fougere2", 6, 1.00, 1.38, true, false); _mettre("rocher", 3, 1.00, 1.50); _nenuphars(5)
		"glace":
			_mettre("cristal", 11, 1.50, 3.75, true, true, l); _mettre("geode", 2, 1.50, 2.12, true, true, l); _mettre("stalagmite", 8, 0.75, 1.62, true, true, null, Color(1.1, 1.25, 1.4)); _mettre("cristal2", 10, 1.2, 2.6, false, false, l2)
			_mettre("oeuf", 2, 1.88, 2.25, true, true, l); _mettre("cerf", 1, 1.0, 1.0, false, true, l2); _mettre("rocher", 4, 1.12, 1.88, true, true, null, Color(1.2, 1.25, 1.3))

func _nenuphars(n: int) -> void:
	for k in n:
		var a := _rng.randf() * TAU; var r := _mare.z * _rng.randf_range(0.3, 0.75)
		_poser("secrets/nenuphar", Vector3(_mare.x + cos(a) * r, -0.75, _mare.y + sin(a) * r), _rng.randf() * TAU, _rng.randf_range(0.45, 0.6), false)

func _sortie_lumiere() -> void:
	# la clarté du jour par où l'on est venu
	var l := SpotLight3D.new(); l.light_color = Color(0.85, 0.92, 1.0); l.light_energy = 5.0; l.spot_range = 13.0; l.spot_angle = 42.0; l.light_cull_mask = 0xFFFFF ^ COUCHE_GENS
	l.position = Vector3(0, 3.6, rz - 0.6); add_child(l); l.rotation_degrees = Vector3(-38, 0, 0)
	_poser("secrets/entree", Vector3(0, -0.15, rz - 1.3), PI, 0.85, true)
	var q := MeshInstance3D.new(); var qm := QuadMesh.new(); qm.size = Vector2(2.2, 2.5); q.mesh = qm
	var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.albedo_color = Color(1.5, 1.7, 1.9); q.material_override = m
	q.position = Vector3(0, 1.0, rz - 1.45); q.rotation.y = PI; add_child(q)
	inter.append({"p": origine + Vector3(0, 0, rz - 2.2), "r": 1.9, "t": "sortir", "f": func(): sortie.emit()})

func _tresor() -> void:
	var c := Vector3(0, 0, -rz + 4.6)
	for k in 3: _bloc("wall_stone#8d8676", c + Vector3(0, 0.13 * k - 0.05, 0), Vector3(4.6 - k * 0.9, 0.18, 4.0 - k * 0.8))
	var y := 0.34
	_poser("tresor", c + Vector3(0, y, 0), 0.0, 1.35)
	for q in [Vector3(-1.1, y, 0.35), Vector3(1.1, y, 0.3)]: _poser("pieces", q + c, _rng.randf() * TAU, 0.9, false)
	for q in [Vector3(-1.9, -0.05, -1.3), Vector3(2.0, -0.05, -1.2)]: _poser("secrets/tas_or", q + c, _rng.randf() * TAU, 0.45, false)
	coffres.append(origine + c + Vector3(0, y, 0))
	# la barrière de lumière
	_barriere = MeshInstance3D.new(); var cy := CylinderMesh.new(); cy.top_radius = 2.7; cy.bottom_radius = 2.7; cy.height = 3.4; cy.cap_top = false; cy.cap_bottom = false; cy.radial_segments = 48; _barriere.mesh = cy
	var sm := ShaderMaterial.new(); sm.shader = load("res://shaders/barriere.gdshader"); sm.set_shader_parameter("couleur", GROTTES[theme].lum2); _barriere.material_override = sm
	_barriere.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; _barriere.position = c + Vector3(0, 1.6, 0); add_child(_barriere)
	_barriere_c = StaticBody3D.new(); add_child(_barriere_c)
	for k in 16:
		var a := TAU * k / 16.0; _solide(c + Vector3(cos(a) * 2.7, 1.7, sin(a) * 2.7), Vector3(0.2, 3.4, 1.15), _barriere_c, -a)
	inter.append({"p": origine + c, "r": 3.9, "t": "", "f": func(): pass, "barriere": true})

func _runes() -> void:
	var m := -1.0 if _mare.x < 0.0 else 1.0
	for k in 3:
		var v := [Vector2(-m * rx * 0.6, -rz * 0.25), Vector2(m * rx * 0.5, rz * 0.6), Vector2(-m * rx * 0.52, rz * 0.52)][k] as Vector2
		_prendre(v, 1.0)
		var p := Vector3(v.x, _sol_y(v.x, v.y), v.y)
		_bloc("wall_stone#7a7468", p - Vector3(0, 0.1, 0), Vector3(0.8, 0.5, 0.8))
		var n := _poser("secrets/rune", p + Vector3(0, 0.4, 0), atan2(-v.x, -v.y), 1.5, false)
		inter.append({"p": origine + p, "r": 1.7, "t": "toucher la pierre runique", "f": _toucher.bind(n, p), "rune": n})

func _toucher(n: Node3D, p: Vector3) -> void:
	for i in inter.size(): if (inter[i] as Dictionary).get("rune") == n: inter.remove_at(i); break
	runes += 1
	var c: Color = GROTTES[theme].lum2
	_briller(n, c, 1.1); _lumiere(p + Vector3(0, 1.4, 0), c, 2.5, 6.0)
	rune_touchee.emit(runes)
	if runes < 3: return
	verrou = -1
	for i in inter.size(): if (inter[i] as Dictionary).get("barriere", false): inter.remove_at(i); break
	_barriere_c.queue_free()
	var tw := create_tween(); tw.tween_property(_barriere, "scale", Vector3(1.0, 0.01, 1.0), 1.4).set_trans(Tween.TRANS_CUBIC); tw.parallel().tween_property(_barriere, "position:y", 0.05, 1.4).set_trans(Tween.TRANS_CUBIC)
	tw.tween_callback(_barriere.hide)
	barriere_tombee.emit()

## déjà conquis : les runes brillent, plus de barrière
func ouvrir_tout() -> void:
	for x in inter.duplicate():
		if x.has("rune"): _briller(x.rune, GROTTES[theme].lum2, 1.1)
	inter = inter.filter(func(x): return not x.has("rune") and not x.has("barriere"))
	runes = 3; verrou = -1; _barriere_c.queue_free(); _barriere.hide()

func _coffre_secret(v: Vector2) -> void:
	var p := Vector3.INF
	for k in 90:
		var q := v + Vector2(_rng.randf_range(-1, 1), _rng.randf_range(-1, 1)) * (0.14 * k); var ok := true
		for c in _cercles: if q.distance_to(c[0]) < float(c[1]) + 0.55: ok = false; break
		if ok and Vector2(q.x / rx, q.y / rz).length() < 0.74: p = Vector3(q.x, _sol_y(q.x, q.y), q.y); break
	if p == Vector3.INF: return
	_prendre(Vector2(p.x, p.z), 0.7)
	_poser("coffre", p - Vector3(0, 0.03, 0), atan2(-p.x, -p.z), 1.1); coffres.append(origine + p)

func _poussieres(c: Color) -> void:
	var p := Effets.particules(70, 7.0, 0.05, c, Color(1, 1, 1)); p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX; p.emission_box_extents = Vector3(rx * 0.7, ht * 0.35, rz * 0.7)
	p.gravity = Vector3.ZERO; p.initial_velocity_min = 0.05; p.initial_velocity_max = 0.25; p.spread = 180.0; p.preprocess = 6.0; p.position = Vector3(0, ht * 0.38, 0); add_child(p); p.emitting = true
