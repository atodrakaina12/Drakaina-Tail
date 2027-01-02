class_name LieuxSecrets extends Node3D
## Les vingt lieux secrets du royaume (3.3) : une bouche de grotte cachée dans la nature, loin des routes. Des lucioles
## et une faible lueur la trahissent de près. Rien ne les montre sur la carte tant qu'on ne les a pas trouvés ; les
## habitués des tavernes et des guildes en parlent à demi-mot. (Places choisies par tools/secrets/placer.gd.)

const FICHIER := "res://assets/secrets/lieux.json"
const VU := 420.0
var jeu
var liste := []                # [{id, nom, theme, x, y, z, a, niv, tresor, ville}]
var trouves := {}              # id -> true : on y est entré
var _vus := {}                 # id -> nœud de l'entrée
var _dits := {}
var _t := 0.0

func setup(j) -> void:
	jeu = j
	var d = JSON.parse_string(FileAccess.get_file_as_string(FICHIER))
	if d is Dictionary: liste = d.lieux

func pos(s: Dictionary) -> Vector3: return Vector3(float(s.x), float(s.y), float(s.z))
func devant(s: Dictionary) -> Vector3: return Vector3(sin(float(s.a)), 0, cos(float(s.a)))

func maj(dt: float, p: Vector3) -> void:
	_t -= dt
	if _t > 0.0: return
	_t = 0.4
	for s: Dictionary in liste:
		var id := String(s.id); var d := Vector2(float(s.x) - p.x, float(s.z) - p.z).length()
		if d < VU and not _vus.has(id): _vus[id] = _batir(s)
		elif d > VU + 60.0 and _vus.has(id): (_vus[id] as Node).queue_free(); _vus.erase(id)
		if d < 55.0 and not trouves.has(id) and not _dits.has(id):
			_dits[id] = true
			jeu._toast("Des lueurs dansent entre les rochers… Il y a quelque chose de caché par ici.")

func _batir(s: Dictionary) -> Node3D:
	var n := Node3D.new(); add_child(n); n.position = pos(s); n.rotation.y = float(s.a)
	var th: Dictionary = LieuSecret.GROTTES[String(s.theme)]
	var r := RandomNumberGenerator.new(); r.seed = hash(String(s.id))
	var corps := StaticBody3D.new(); n.add_child(corps)
	var f := func(nom: String, p: Vector3, yaw: float, e, solide := false) -> void:
		var ps := Interieur._modele(nom)
		if ps == null: return
		var ev: Vector3 = e if e is Vector3 else Vector3.ONE * float(e)
		var bb := Interieur.boite(nom); var h := Node3D.new(); n.add_child(h); h.position = p; h.rotation.y = yaw
		var m: Node3D = ps.instantiate(); h.add_child(m); m.scale *= ev; var c := bb.get_center() * ev; m.position += -Vector3(c.x, bb.position.y * ev.y, c.z)
		if solide:
			var cs := CollisionShape3D.new(); var b := BoxShape3D.new(); b.size = bb.size * ev * 0.9; cs.shape = b; cs.position = p + Vector3(0, bb.size.y * ev.y * 0.45, 0); cs.rotation.y = yaw; corps.add_child(cs)
	f.call("secrets/entree", Vector3(0, -0.35, 0), 0.0, Vector3(1.0, 1.0, 1.5), true)
	# ce qui la cache : gros rochers moussus derrière et sur les côtés, fougères et champignons devant
	for q in [[-3.1, -0.9, 1.9], [3.1, -0.8, 1.8], [0.0, -3.0, 2.6], [-2.1, -2.8, 2.1], [2.2, -2.7, 2.2]]:
		var w := Basis(Vector3.UP, float(s.a)) * Vector3(q[0], 0, q[1])
		f.call("secrets/rocher_mousse", Vector3(q[0], WD.h0(n.position.x + w.x, n.position.z + w.z) - n.position.y - 0.5, q[1]), r.randf() * TAU, q[2], true)
	for k in (0 if String(s.theme) == "glace" or n.position.y > 1000.0 else 9):
		var x := r.randf_range(-4.5, 4.5); var z := r.randf_range(0.6, 4.0)
		if absf(x) < 1.4: x = 1.6 * signf(x)
		var w := Basis(Vector3.UP, float(s.a)) * Vector3(x, 0, z)
		f.call(["secrets/fougere", "secrets/fougere2", "secrets/champis"][k % 3], Vector3(x, WD.h0(n.position.x + w.x, n.position.z + w.z) - n.position.y - 0.04, z), r.randf() * TAU, r.randf_range(0.7, 1.2))
	var noir := MeshInstance3D.new(); var qm := QuadMesh.new(); qm.size = Vector2(2.6, 2.6); noir.mesh = qm
	var mn := StandardMaterial3D.new(); mn.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; mn.albedo_color = (th.lum as Color) * 0.05; noir.material_override = mn; noir.position = Vector3(0, 1.0, -0.25); n.add_child(noir)
	var l := OmniLight3D.new(); l.light_color = th.lum; l.light_energy = 2.2; l.omni_range = 6.0; l.position = Vector3(0, 1.3, 1.0); n.add_child(l)
	l.distance_fade_enabled = true; l.distance_fade_begin = 90.0; l.distance_fade_length = 30.0
	var p := Effets.particules(26, 4.0, 0.07, th.lum, Color(1, 1, 0.9)); p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX; p.emission_box_extents = Vector3(3.5, 1.2, 2.5)
	p.gravity = Vector3.ZERO; p.spread = 180.0; p.initial_velocity_min = 0.15; p.initial_velocity_max = 0.5; p.position = Vector3(0, 1.3, 1.6); n.add_child(p); p.emitting = true
	return n

## l'entrée à portée de main
func proche(p: Vector3) -> Dictionary:
	for s: Dictionary in liste:
		if not _vus.has(String(s.id)): continue
		var q := pos(s) + devant(s) * 1.4
		if Vector2(q.x - p.x, q.z - p.z).length() < 2.3 and absf(q.y - p.y) < 2.5: return s
	return {}

func nb() -> int: return trouves.size()

## ce qu'on raconte à la taverne : le secret le plus proche qu'on n'a pas encore trouvé
func rumeur(p: Vector3) -> String:
	var best := {}; var bd := 9000.0
	for s: Dictionary in liste:
		var d := Vector2(float(s.x) - p.x, float(s.z) - p.z).length()
		if not trouves.has(String(s.id)) and d < bd: bd = d; best = s
	if best.is_empty(): return ""
	var v := Vector2(float(best.x) - p.x, float(best.z) - p.z)
	var dirs := ["l'est", "le sud-est", "le sud", "le sud-ouest", "l'ouest", "le nord-ouest", "le nord", "le nord-est"]
	var o: String = dirs[int(roundf(v.angle() / (PI / 4.0)) + 8) % 8]
	return "Approche… Un vieux chasseur jure avoir vu des lueurs entre les rochers, vers %s, à environ %d pas d'ici. Il n'a jamais osé entrer." % [o, int(roundf(bd / 50.0) * 50.0)]

func vers_dict() -> Array: return trouves.keys()
func depuis(a) -> void:
	trouves = {}; _dits = {}
	if a is Array: for k in a: trouves[String(k)] = true
