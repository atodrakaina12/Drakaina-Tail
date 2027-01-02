class_name Details extends Node3D
## Les petits détails (3.3), posés autour du joueur et repris quand il s'éloigne :
## - en ville, devant les portes : enseignes des boutiques, lanternes qui s'allument le soir, jardinières, pots de fleurs,
##   bancs, tonneaux, charrettes, abreuvoirs, chats assis au soleil ; fumée des cheminées ;
## - dans la nature : troncs couchés, souches moussues, rochers couverts de fougères, champignons ;
## - dans l'air : papillons le jour, lucioles la nuit, feuilles des bois, flocons, poussière du désert, vols d'oiseaux.

const VILLE := 75.0
const CASE := 40.0
const ENSEIGNES := {"taverne": ["Taverne", Color(0.55, 0.2, 0.1)], "boulangerie": ["Boulangerie", Color(0.6, 0.38, 0.12)], "forge": ["Forge", Color(0.2, 0.2, 0.24)], "alchimiste": ["Alchimie", Color(0.2, 0.35, 0.22)],
	"bibliotheque": ["Bibliothèque", Color(0.16, 0.24, 0.42)], "tailleur": ["Couture", Color(0.42, 0.16, 0.36)], "atelier": ["Menuiserie", Color(0.4, 0.26, 0.14)]}

var jeu
var actif := true
var _portes := {}             # indice de porte -> Node3D
var _nature := {}             # Vector2i -> Node3D
var _a_faire: Array = []      # portes et cases à construire, une ou deux par image
var _t := 0.0
var _lampes: Array = []       # [OmniLight3D, graine]
var _air := {}                # nom -> CPUParticles3D
var _fumees: Array[CPUParticles3D] = []
var _oiseaux: MultiMeshInstance3D
var _t_vol := 0.0
var _vol_o := Vector3.ZERO
var _vol_d := Vector3.RIGHT
var nb_objets := 0

func setup(j) -> void:
	jeu = j
	for i in 10:
		var f := Effets.particules(16, 6.0, 0.9, Color(0.62, 0.62, 0.65, 0.5), Color(0.75, 0.75, 0.78, 0.5), false)
		f.direction = Vector3(0.25, 1, 0.1); f.spread = 9.0; f.gravity = Vector3(0.12, 0.05, 0.05); f.initial_velocity_min = 0.6; f.initial_velocity_max = 1.0
		f.color_ramp = _rampe([[0.0, Color(0.7, 0.7, 0.72, 0.0)], [0.12, Color(0.7, 0.7, 0.72, 0.28)], [1.0, Color(0.85, 0.85, 0.88, 0.0)]])
		var c := Curve.new(); c.add_point(Vector2(0, 0.35)); c.add_point(Vector2(1, 1.0)); f.scale_amount_curve = c
		f.visible = false; f.emitting = false; add_child(f); _fumees.append(f)
	_air["papillons"] = _voltigeurs(14, 9.0, Vector3(14, 1.0, 14), 0.16, "res://shaders/papillon.gdshader")
	_air["lucioles"] = _points(40, 6.0, Vector3(16, 1.3, 16), 0.07, Color(0.75, 1.0, 0.35), true, 0.35, Vector3.ZERO)
	_air["feuilles"] = _voltigeurs(16, 9.0, Vector3(16, 1.0, 16), 0.14, "res://shaders/feuille_vole.gdshader", Vector3(0.1, -0.12, 0.05))
	_air["flocons"] = _points(180, 7.0, Vector3(14, 1.0, 14), 0.045, Color(0.95, 0.97, 1.0), false, 0.5, Vector3(0.1, -0.05, 0.0))
	_air["poussiere"] = _points(60, 5.0, Vector3(16, 2.0, 16), 0.05, Color(0.85, 0.72, 0.5), false, 1.6, Vector3(0.5, 0, 0.1))
	# un vol d'oiseaux, en V, très haut
	_oiseaux = MultiMeshInstance3D.new(); var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D
	var q := QuadMesh.new(); q.size = Vector2(1.5, 0.7); q.subdivide_width = 3; q.orientation = PlaneMesh.FACE_Y; mm.mesh = q; mm.instance_count = 11
	for k in 11:
		var r := float((k + 1) / 2); var s := 1.0 if k % 2 == 0 else -1.0
		mm.set_instance_transform(k, Transform3D(Basis.IDENTITY, Vector3(s * r * 2.1 + sin(k * 7.0) * 0.5, sin(k * 3.0) * 0.5, r * 1.9 + cos(k * 5.0) * 0.5)))
	var sm := ShaderMaterial.new(); sm.shader = load("res://shaders/oiseau.gdshader"); _oiseaux.multimesh = mm; _oiseaux.material_override = sm
	_oiseaux.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; _oiseaux.visible = false; _oiseaux.top_level = true; add_child(_oiseaux)

static func _rampe(l: Array) -> Gradient:
	var g := Gradient.new(); g.offsets = PackedFloat32Array(l.map(func(x): return x[0])); g.colors = PackedColorArray(l.map(func(x): return x[1])); return g

func _base(p: CPUParticles3D, boite: Vector3, vit: float, grav: Vector3) -> CPUParticles3D:
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX; p.emission_box_extents = boite; p.spread = 180.0
	p.initial_velocity_min = vit * 0.4; p.initial_velocity_max = vit; p.gravity = grav; p.emitting = false; p.visible = false; p.top_level = true
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; p.visibility_aabb = AABB(Vector3(-30, -12, -30), Vector3(60, 30, 60)); add_child(p)
	return p

func _points(n: int, vie: float, boite: Vector3, taille: float, c: Color, lueur: bool, vit: float, grav: Vector3) -> CPUParticles3D:
	var p := Effets.particules(n, vie, taille, c, c, lueur)
	p.color_ramp = _rampe([[0.0, Color(c, 0.0)], [0.2, Color(c, 0.9)], [0.45, Color(c, 0.25 if lueur else 0.9)], [0.7, Color(c, 0.9)], [1.0, Color(c, 0.0)]])
	return _base(p, boite, vit, grav)

func _voltigeurs(n: int, vie: float, boite: Vector3, taille: float, sh: String, grav := Vector3.ZERO) -> CPUParticles3D:
	var p := CPUParticles3D.new(); p.amount = n; p.lifetime = vie; p.randomness = 0.6
	var q := QuadMesh.new(); q.size = Vector2.ONE * taille; q.subdivide_width = 1; q.orientation = PlaneMesh.FACE_Y; p.mesh = q
	var m := ShaderMaterial.new(); m.shader = load(sh); p.material_override = m
	p.angle_min = 0.0; p.angle_max = 360.0; p.particle_flag_rotate_y = true
	p.hue_variation_min = -1.0; p.hue_variation_max = 1.0; p.color = Color(1.0, 0.55, 0.2)
	p.tangential_accel_min = -0.3; p.tangential_accel_max = 0.3
	return _base(p, boite, 0.7, grav)

func vider() -> void:
	for d: Dictionary in [_portes, _nature]:
		for k in d: if d[k] != null: (d[k] as Node).queue_free()
		d.clear()
	_a_faire.clear(); _lampes.clear()
	for k in _air: (_air[k] as CPUParticles3D).emitting = false; (_air[k] as CPUParticles3D).visible = false
	for f in _fumees: f.emitting = false; f.visible = false

func maj(dt: float, p: Vector3) -> void:
	if not actif: return
	for k in (2 if jeu.vue == "" else 2000):          # (captures : tout de suite)
		if _a_faire.is_empty(): break
		var x: Array = _a_faire.pop_front()
		if x[0] == "porte": if _portes.has(x[1]) and _portes[x[1]] == null: _portes[x[1]] = _porte(int(x[1]))
		if x[0] == "case": if _nature.has(x[1]) and _nature[x[1]] == null: _nature[x[1]] = _case(x[1])
	_vol(dt, p)
	_t -= dt
	if _t > 0.0: return
	_t = 0.5
	_choisir(p); _airs(p); _lumieres(); _cheminees(p)

func _choisir(p: Vector3) -> void:
	var V: Villes = jeu.villes
	var k := Vector2i(floori(p.x / 32.0), floori(p.z / 32.0)); var vus := {}
	for dx in range(-3, 4):
		for dz in range(-3, 4):
			for i: int in V._portes_case.get(k + Vector2i(dx, dz), []):
				var q: Vector3 = V.portes[i].p
				if Vector2(q.x - p.x, q.z - p.z).length() < VILLE: vus[i] = true
	for i in vus: if not _portes.has(i): _portes[i] = null; _a_faire.append(["porte", i])
	for i in _portes.keys():
		if vus.has(i): continue
		var q: Vector3 = V.portes[i].p
		if Vector2(q.x - p.x, q.z - p.z).length() > VILLE + 20.0:
			if _portes[i] != null: (_portes[i] as Node).queue_free()
			_portes.erase(i)
	var c := Vector2i(floori(p.x / CASE), floori(p.z / CASE))
	for dx in range(-2, 3):
		for dz in range(-2, 3):
			var q := c + Vector2i(dx, dz)
			if not _nature.has(q): _nature[q] = null; _a_faire.append(["case", q])
	for q: Vector2i in _nature.keys():
		if maxi(absi(q.x - c.x), absi(q.y - c.y)) > 3:
			if _nature[q] != null: (_nature[q] as Node).queue_free()
			_nature.erase(q)

func _objet(n: Node3D, nom: String, p: Vector3, yaw: float, e := 1.0, ombre := true) -> void:
	var ps := Interieur._modele(nom)
	if ps == null: return
	var bb := Interieur.boite(nom); var h := Node3D.new(); n.add_child(h); h.position = p; h.rotation.y = yaw
	var m: Node3D = ps.instantiate(); h.add_child(m); m.scale *= e; var c := bb.get_center() * e; m.position += -Vector3(c.x, bb.position.y * e, c.z)
	for g: GeometryInstance3D in m.find_children("*", "GeometryInstance3D", true, false):
		g.visibility_range_end = VILLE if bb.size.length() * e > 0.9 else 45.0
		if not ombre: g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	nb_objets += 1

## ce qui orne une maison, à côté de sa porte (rien devant, ni là où le sol et le seuil ne sont pas au même niveau)
func _porte(i: int) -> Node3D:
	var e: Dictionary = jeu.villes.portes[i]
	var n := Node3D.new(); add_child(n); var o: Vector3 = e.p; n.position = o
	var d: Vector3 = e.dehors; var t := Vector3(-d.z, 0, d.x); var yaw := atan2(d.x, d.z)
	var b: Dictionary = e.b; var r := RandomNumberGenerator.new(); r.seed = hash("d%d_%d" % [int(b.get("graine", 0)), i])
	var genre := Interieur.genre_de(b); var grand := String(b.type) != "maison"; var l := 2.2 if grand else 1.0
	var cote := 1.0 if r.randf() < 0.5 else -1.0
	# lanterne près de la porte
	if r.randf() < (1.0 if grand or genre != "maison" else 0.4):
		for s: float in ([-1.0, 1.0] if grand else [cote]):
			var q := t * s * (l + 0.1) + d * 0.16 + Vector3(0, 1.75, 0)
			_objet(n, "lanterne", q, yaw, 0.95, false)
			var lp := OmniLight3D.new(); lp.light_color = Color(1.0, 0.68, 0.36); lp.omni_range = 6.0; lp.light_energy = 0.0; lp.visible = false; lp.position = q + d * 0.35 + Vector3(0, 0.15, 0)
			lp.distance_fade_enabled = true; lp.distance_fade_begin = 35.0; lp.distance_fade_length = 15.0; n.add_child(lp); _lampes.append([lp, r.randf()])
	# enseigne en bois, perpendiculaire au mur
	if ENSEIGNES.has(genre):
		var q := -t * cote * (l + 0.15) + Vector3(0, 2.45, 0)
		var pl := MeshInstance3D.new(); var bx := BoxMesh.new(); bx.size = Vector3(0.05, 0.42, 0.95); pl.mesh = bx
		var mt := StandardMaterial3D.new(); mt.albedo_color = ENSEIGNES[genre][1]; mt.roughness = 0.8; pl.material_override = mt; pl.position = q + d * 0.68; pl.rotation.y = yaw; n.add_child(pl)
		var br := MeshInstance3D.new(); var b2 := BoxMesh.new(); b2.size = Vector3(0.05, 0.05, 1.2); br.mesh = b2; var mb := StandardMaterial3D.new(); mb.albedo_color = Color(0.08, 0.07, 0.07); br.material_override = mb
		br.position = q + d * 0.6 + Vector3(0, 0.27, 0); br.rotation.y = yaw; n.add_child(br)
		for s: float in [-1.0, 1.0]:
			var x := Label3D.new(); x.text = ENSEIGNES[genre][0]; x.font = StyleUI.police("titre") if StyleUI.police("titre") else null; x.font_size = 48; x.pixel_size = 0.0026 if x.text.length() < 10 else 0.0021
			x.modulate = Color(1.0, 0.88, 0.6); x.outline_size = 0; x.position = pl.position + Basis(Vector3.UP, yaw) * Vector3(0.03 * s, 0, 0); x.rotation.y = yaw + PI * 0.5 * s; x.visibility_range_end = 40.0; n.add_child(x)
	# au pied du mur, des deux côtés
	var L := float(b.get("l", 9.0))
	for s: float in [-1.0, 1.0]:
		if r.randf() > 0.72: continue
		var u := l + r.randf_range(0.55, 1.1)
		if u + 0.6 > L * 0.5 + 1.0: continue
		var q := o + t * s * u + d * 0.45
		var g := WD.h0(q.x, q.z)
		if absf(g - o.y) > 0.28: continue
		var v := Vector3(q.x - o.x, g - o.y, q.z - o.z); var z := r.randf(); var ch := jeu.sons.c as Dictionary
		if genre == "taverne": _objet(n, "rues/tonneau" if z < 0.6 else "rues/banc", v, yaw, 1.05)
		elif genre == "forge": _objet(n, "rues/bois" if z < 0.5 else "trempe", v + d * 0.2, yaw, 0.7)
		elif genre == "boulangerie" and z < 0.5: _objet(n, "sac", v, yaw)
		elif float(ch.get("neige", 0.0)) > 0.5: _objet(n, "rues/bois" if z < 0.5 else "rues/tonneau", v + d * 0.15, yaw, 0.7)
		elif z < 0.22: _objet(n, "rues/jardiniere", v, yaw, 1.15)
		elif z < 0.40: _objet(n, "rues/mums", v, yaw, r.randf_range(0.7, 0.95))
		elif z < 0.52: _objet(n, "rues/arbuste", v, r.randf() * TAU, 0.75)
		elif z < 0.66: _objet(n, "rues/banc", v, yaw)
		elif z < 0.74: _objet(n, "rues/tonneau", v, r.randf() * TAU)
		elif z < 0.80: _objet(n, "rues/massif", v + d * 0.1, yaw, 0.75)
		elif z < 0.86: _objet(n, "rues/panier_fruits", v, r.randf() * TAU, 0.9)
		elif z < 0.91: _objet(n, "rues/brouette", v + d * 0.3, yaw + 1.3)
		elif z < 0.97: _objet(n, "rues/chat" if r.randf() < 0.6 else "rues/chat_noir", v, yaw + r.randf_range(-0.8, 0.8), 1.1)
		else: _objet(n, "olivier", v, 0.0, 0.8)
	return n

## un coin de nature : quelques objets, choisis selon le sol
func _case(c: Vector2i) -> Node3D:
	var n := Node3D.new(); add_child(n); var r := RandomNumberGenerator.new(); r.seed = hash(c) + 977
	for k in 3:
		if r.randf() > 0.5: continue
		var x := (float(c.x) + r.randf()) * CASE; var z := (float(c.y) + r.randf()) * CASE; var y := WD.h0(x, z)
		if y < 0.8 or WD.route_at(x, z).w > 0.5 or WD.normal(x, z).y < 0.9: continue
		if jeu.eaux and jeu.eaux.water_level(x, z) > -999.0: continue
		var vp: Dictionary = jeu.villes.ville_proche(x, z)
		if not vp.is_empty() and Vector2(float(vp.cx) - x, float(vp.cz) - z).length() < float(vp.r) * 1.15: continue
		var s := SonsMonde.sol_carte(x, z); var nom := ""; var e := r.randf_range(0.8, 1.25); var u := r.randf()
		match s:
			"foret", "aiguilles", "feuilles", "sousbois": nom = ["rues/tronc", "rues/tronc_mousse", "rues/souche_mousse", "rues/champis", "secrets/fougere", "rues/champis", "secrets/racines", "rues/rocher_mousse"][int(u * 8.0) % 8]
			"neige": nom = "rues/tronc_neige" if u < 0.4 else ""
			"herbe", "prairie", "terre": nom = ["rues/rocher_mousse", "rues/souche", "rues/champis", "secrets/rocher", "", ""][int(u * 6.0) % 6]
		if nom != "": _objet(n, nom, Vector3(x, y - 0.06, z), r.randf() * TAU, e * (1.5 if nom.ends_with("champis") else 1.0))
	return n

func _lumieres() -> void:
	var nuit := smoothstep(0.25, 0.7, float(jeu.sky.night_factor()))
	for i in range(_lampes.size() - 1, -1, -1):
		var l = _lampes[i][0]
		if not is_instance_valid(l): _lampes.remove_at(i); continue
		(l as OmniLight3D).visible = nuit > 0.02; (l as OmniLight3D).light_energy = 1.5 * nuit

func _airs(p: Vector3) -> void:
	var c: Dictionary = jeu.sons.c; var nuit := float(c.get("nuit", 0.0)); var neige := float(c.get("neige", 0.0)); var sable := float(c.get("sable", 0.0))
	var foret := float(c.get("foret", 0.0)); var ville := float(c.get("ville", 0.0)); var ok: bool = jeu.etat == "jeu" and jeu.donjon == null and not jeu.flying
	var doux := 1.0 if neige < 0.3 and sable < 0.4 and p.y > 0.5 else 0.0
	var v := {"papillons": nuit < 0.2 and doux > 0.0 and foret < 0.8, "lucioles": nuit > 0.5 and doux > 0.0 and ville < 0.5, "feuilles": foret > 0.35 and doux > 0.0,
		"flocons": neige > 0.45, "poussiere": sable > 0.55}
	for k: String in v:
		var q: CPUParticles3D = _air[k]; var on: bool = ok and bool(v[k])
		if on:
			if not q.visible or q.global_position.distance_to(p) > 9.0: q.global_position = p + Vector3(0, {"papillons": 1.3, "lucioles": 1.2, "feuilles": 5.0, "flocons": 6.0, "poussiere": 1.5}[k], 0)
			q.visible = true
		q.emitting = on

func _cheminees(p: Vector3) -> void:
	var l: Array = jeu.villes.cheminees_proches(p, 110.0)
	l.sort_custom(func(a, b): return (a as Vector3).distance_squared_to(p) < (b as Vector3).distance_squared_to(p))
	for i in _fumees.size():
		var f := _fumees[i]; var on: bool = i < l.size() and jeu.donjon == null
		if on: f.position = l[i]
		f.visible = on; f.emitting = on

func _vol(dt: float, p: Vector3) -> void:
	_t_vol -= dt
	if _oiseaux.visible:
		_vol_o += _vol_d * dt * 11.0; _oiseaux.global_position = _vol_o
		if _t_vol < 0.0 or jeu.donjon != null: _oiseaux.visible = false; _t_vol = randf_range(25.0, 70.0)
	elif _t_vol < 0.0 and jeu.donjon == null and float((jeu.sons.c as Dictionary).get("nuit", 0.0)) < 0.3:
		var a := randf() * TAU; _vol_d = Vector3(cos(a), 0, sin(a)); _vol_o = p - _vol_d * 220.0 + Vector3(-_vol_d.z, 0, _vol_d.x) * randf_range(-60, 60) + Vector3(0, randf_range(35, 60), 0)
		_oiseaux.rotation.y = atan2(-_vol_d.x, -_vol_d.z); _oiseaux.visible = true; _t_vol = 42.0
