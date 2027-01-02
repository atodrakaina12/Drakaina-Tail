extends Donjon
class_name Interieur
## L'intérieur d'un bâtiment, bâti quand on pousse la porte (même principe que les donjons : une zone à part, le reste
## du monde caché). Chaque bâtiment a toujours le même intérieur : tout est tiré de sa graine. Maisons de deux niveaux,
## taverne, boulangerie, forge, alchimiste, bibliothèque, tailleur, atelier, guilde, église, hôtel de ville, palais.
## Dans certains, un passage secret : une bibliothèque qui coulisse, une trappe sous le tapis, un autel qui glisse.
## Repère : x le long de la façade, la porte sur le mur du sud (+z), on entre en regardant vers -z.

const DOSSIER := "res://assets/interieur/"
const NOMS := {"maison": "Maison", "taverne": "Taverne", "boulangerie": "Boulangerie", "forge": "Forge", "alchimiste": "Boutique d'alchimie",
	"bibliotheque": "Bibliothèque", "tailleur": "Atelier de couture", "atelier": "Atelier du menuisier", "guilde": "Maison de la guilde",
	"eglise": "Église", "cathedrale": "Cathédrale Kardéa", "hotel_de_ville": "Hôtel de ville", "palais": "Palais royal"}
## les meubles de bois clair, teintés en bois plus sombre pour le royaume
const BOIS_CLAIR := ["armoire", "biblio", "commode", "chevet", "cuisine", "placard", "bureau", "table", "lit", "miroir", "chaise", "tabouret", "caisse", "etagere", "chaise2"]
const PRENOMS_F := ["Élise", "Mila", "Nora", "Ambre", "Jeanne", "Lina", "Rose", "Maëlle", "Agathe", "Iris", "Colette", "Flora"]
const PRENOMS_H := ["Hugo", "Basile", "Armand", "Théo", "Gaspard", "Lucien", "Octave", "Marius", "Félix", "Anselme", "Tibère", "Victor"]

const MEUBLES := ["aiguiere", "alchimie", "ancre", "applique", "armoire", "armure", "autel", "balai", "balance", "banc", "banc_long", "barre", "biblio", "bougies", "bourse", "brasero", "buches", "bureau", "caisse", "caisse2", "carte", "chaise", "chaise2", "chaudron", "chevet", "chope", "clefs", "cocotte", "coffre", "colonne", "commode", "comptoir", "corbeille", "coussin", "cranes", "cristaux", "cuisine", "ecu", "enclume", "epee", "etagere", "fauteuil", "flacon", "foin", "four", "fromage", "gateau", "gisant", "grimoire", "gueridon", "harpe", "herbes", "horloge", "jarre", "lanterne", "lit", "lit_grand", "longue", "lustre", "lustre_cristal", "lutrin", "marteau", "miroir", "olivier", "os", "outils", "pain", "panier", "piano", "pieces", "placard", "plante", "pomme", "potion", "ratelier", "rideau", "rouleaux", "rune", "sac", "seau", "sofa", "statue", "statue_anges", "table", "tabouret", "tapis", "tapis_long", "toile", "tombeau", "tonneau", "tonneau2", "trempe", "tresor", "treteaux", "trone", "vin"]      # chargés en arrière-plan dès l'écran titre

static var _modeles := {}
static var _boites := {}
static var _matieres := {}
static var _tailles := {}
static var _hd := {}                # les matières qui existent en haute définition

var genre := "maison"
var bat := {}
var corps_i: StaticBody3D
var inter: Array = []          # [{p: Vector3 (monde), r: rayon, t: texte, f: Callable}]
var gens: Array = []           # les habitants du lieu (Habitants.Habitant)
var nuit := 0.0
var secret := {}               # {ouvert, noeud, vers: Vector3, indice: Vector3}
var _lots := {}                # matière -> [sommets, normales, uv, tangentes]
var _bois := Color(0.6, 0.43, 0.3)
var _rumeur := ""
var _tissu := Color(0.6, 0.15, 0.15)
var _lum: Array[OmniLight3D] = []
var _ombres := 0
var nb_meubles := 0
var a_etage := false

# ---------------------------------------------------------------- choix du genre (toujours le même pour un bâtiment)
static func genre_de(b: Dictionary) -> String:
	var t := String(b.get("type", "maison"))
	if t != "maison": return t
	var r := float(hash("%d_%d_%d" % [int(b.get("graine", 0)), int(float(b.c[0])), int(float(b.c[1]))]) % 1000) / 1000.0
	if r < 0.70: return "maison"
	if r < 0.77: return "taverne"
	if r < 0.82: return "boulangerie"
	if r < 0.86: return "forge"
	if r < 0.90: return "alchimiste"
	if r < 0.935: return "bibliotheque"
	if r < 0.97: return "tailleur"
	return "atelier"

func petit() -> bool: return not (genre in ["guilde", "eglise", "cathedrale", "hotel_de_ville", "palais"])

static func id_de(b: Dictionary) -> String:
	return "int_%d_%d" % [roundi(float(b.c[0])), roundi(float(b.c[1]))]

func construire(d: Dictionary, o: Vector3) -> void:
	def = d; origine = o; bat = d.get("bat", {}); genre = String(d.genre)
	nuit = float(d.get("nuit", 0.0))
	_rng.seed = hash(String(d.id))
	global_position = o
	corps_i = StaticBody3D.new(); corps_i.name = "Murs"; corps_i.set_meta("sol", "bois" if not genre in ["eglise", "cathedrale", "palais", "forge"] else "pierre"); add_child(corps_i)
	_bois = [Color(0.56, 0.45, 0.36), Color(0.45, 0.35, 0.28), Color(0.68, 0.56, 0.44)][_rng.randi() % 3]
	_tissu = [Color(0.62, 0.14, 0.13), Color(0.14, 0.25, 0.5), Color(0.15, 0.4, 0.24), Color(0.5, 0.32, 0.1), Color(0.4, 0.18, 0.45)][_rng.randi() % 5]
	match genre:
		"guilde": _guilde_int()
		"eglise", "cathedrale": _eglise_int()
		"hotel_de_ville": _mairie_int()
		"palais": _palais_int()
		_: _maison_int()
	_finir_matieres()
	_finir_flammes()
	_eclairer_gens()
	var jour := 1.0 - nuit
	ambiance = Color(0.2, 0.2, 0.22).lerp(Color(0.09, 0.085, 0.1), nuit) * (1.25 if genre in ["eglise", "cathedrale", "palais", "guilde", "hotel_de_ville"] else 1.0)
	if jour < 0.0: ambiance = Color(0.1, 0.1, 0.1)

## Les personnages ont leur propre couche de lumière : additionnées, dix petites lampes les feraient briller comme des
## ampoules. Deux lumières douces, rien que pour eux, et la même ambiance que la pièce.
const COUCHE_GENS := 1 << 10
func _eclairer_gens() -> void:
	for k in 2:
		var l := DirectionalLight3D.new(); add_child(l)
		l.light_cull_mask = COUCHE_GENS; l.shadow_enabled = false; l.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_ONLY
		l.light_color = Color(1.0, 0.9, 0.78) if k == 0 else Color(0.75, 0.8, 1.0)
		l.light_energy = 0.75 if k == 0 else 0.25
		l.rotation_degrees = Vector3(-42, 30, 0) if k == 0 else Vector3(-25, 200, 0)
	for h in gens: couche(h, true)

static func couche(n: Node, dedans: bool) -> void:
	for g: GeometryInstance3D in n.find_children("*", "GeometryInstance3D", true, false): g.layers = (g.layers & 2) | (COUCHE_GENS if dedans else 1)

# ---------------------------------------------------------------- matières et surfaces
static func matiere(nom: String) -> StandardMaterial3D:
	if _matieres.has(nom): return _matieres[nom]
	if _tailles.is_empty():
		var j = JSON.parse_string(FileAccess.get_file_as_string(DOSSIER + "mat/matieres.json"))
		if j is Dictionary: _tailles = j
		if Hd.voulue():
			var h = JSON.parse_string(FileAccess.get_file_as_string("res://assets/hd/mat/matieres_hd.json"))
			if h is Dictionary: _hd = h
	var parts := nom.split("#")           # « wall_oak#8a6040 » : la matière ramenée à cette couleur moyenne
	var base := parts[0]
	var m := StandardMaterial3D.new()
	var fin := _hd.has(base)
	if not fin and base.begins_with("g_"): base = {"g_neige": "wall_plaster_white", "g_sol": "floor_concrete", "g_sable": "wall_plaster_clay", "g_herbe": "floor_concrete", "g_galets": "floor_concrete"}.get(base, "wall_stone")
	var p := ("res://assets/hd/mat/" if fin else DOSSIER + "mat/") + base
	var ext := ".png" if fin else ".webp"
	if ResourceLoader.exists(p + "_alb" + ext): m.albedo_texture = load(p + "_alb" + ext)
	if ResourceLoader.exists(p + "_nrm" + ext):
		m.normal_enabled = true; m.normal_texture = load(p + "_nrm" + ext); m.normal_scale = 1.0
	if ResourceLoader.exists(p + "_orm" + ext):
		var orm: Texture2D = load(p + "_orm" + ext)
		m.roughness_texture = orm; m.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GREEN
		m.roughness = 1.0
	else: m.roughness = 0.85
	m.metallic_specular = 0.3
	var inf: Dictionary = (_hd if fin else _tailles).get(base, {"t": [1.0, 1.0], "c": [0.5, 0.5, 0.5]})
	# une photo plus fine garde la couleur moyenne de la matière qu'elle remplace
	if fin and parts.size() < 2 and _tailles.has(base):
		var c0: Array = _tailles[base].c; parts.append(Color(c0[0], c0[1], c0[2]).to_html(false))
	var t: Array = inf.t
	m.uv1_scale = Vector3(1.0 / float(t[0]), 1.0 / float(t[1]), 1.0)
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	if parts.size() > 1:
		var v := Color(parts[1]); var mc: Array = inf.c
		m.albedo_color = Color(v.r / float(mc[0]), v.g / float(mc[1]), v.b / float(mc[2]))
	_matieres[nom] = m
	return m

## un rectangle a-b-c-d (dans l'ordre), tourné vers n ; les UV sont en mètres
func _rect(mt: String, a: Vector3, b: Vector3, c: Vector3, d: Vector3, n: Vector3) -> void:
	if not _lots.has(mt): _lots[mt] = [PackedVector3Array(), PackedVector3Array(), PackedVector2Array(), PackedFloat32Array()]
	var l: Array = _lots[mt]
	var t := (b - a).normalized(); var bt := (d - a).normalized()
	var lu := (b - a).length(); var lv := (d - a).length()
	var u0 := a.dot(t); var v0 := -a.dot(bt)
	var uv := [Vector2(u0, v0), Vector2(u0 + lu, v0), Vector2(u0 + lu, v0 - lv), Vector2(u0, v0 - lv)]
	var s := [a, b, c, d]
	var ordre := [0, 2, 1, 0, 3, 2] if (b - a).cross(d - a).dot(n) > 0.0 else [0, 1, 2, 0, 2, 3]
	var sg := 1.0 if n.cross(t).dot(bt) > 0.0 else -1.0
	for i: int in ordre:
		l[0].append(s[i]); l[1].append(n); l[2].append(uv[i]); l[3].append_array([t.x, t.y, t.z, sg])

## une boîte pleine (centre de la base c, tailles), avec ou sans collision
func _bloc(mt: String, c: Vector3, t: Vector3, solide := true) -> void:
	var x := t.x * 0.5; var z := t.z * 0.5
	var p := [c + Vector3(-x, 0, -z), c + Vector3(x, 0, -z), c + Vector3(x, 0, z), c + Vector3(-x, 0, z)]
	var h := Vector3(0, t.y, 0)
	_rect(mt, p[0], p[1], p[1] + h, p[0] + h, Vector3(0, 0, -1))
	_rect(mt, p[1], p[2], p[2] + h, p[1] + h, Vector3(1, 0, 0))
	_rect(mt, p[2], p[3], p[3] + h, p[2] + h, Vector3(0, 0, 1))
	_rect(mt, p[3], p[0], p[0] + h, p[3] + h, Vector3(-1, 0, 0))
	_rect(mt, p[0] + h, p[1] + h, p[2] + h, p[3] + h, Vector3.UP)
	_rect(mt, p[0], p[1], p[2], p[3], Vector3.DOWN)
	if solide: _solide(c + Vector3(0, t.y * 0.5, 0), t)

func _solide(c: Vector3, t: Vector3, parent: Node = null, yaw := 0.0) -> void:
	var cs := CollisionShape3D.new(); var b := BoxShape3D.new(); b.size = t
	cs.shape = b; cs.position = c; cs.rotation.y = yaw
	(parent if parent else corps_i).add_child(cs)

func _finir_matieres() -> void:
	for mt in _lots:
		var l: Array = _lots[mt]
		var arr := []; arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = l[0]; arr[Mesh.ARRAY_NORMAL] = l[1]; arr[Mesh.ARRAY_TEX_UV] = l[2]; arr[Mesh.ARRAY_TANGENT] = l[3]
		var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		m.surface_set_material(0, matiere(mt))
		var mi := MeshInstance3D.new(); mi.mesh = m; add_child(mi)
	_lots.clear()

# ---------------------------------------------------------------- une pièce
## pièce : {x0, x1, z0, z1, y, h, rects: occupés au sol, mur, sol, plaf, baies: {N,S,E,O: [[u0,u1,y0,y1,genre]]}}
func _piece(x0: float, x1: float, z0: float, z1: float, y: float, h: float, mur: String, sol: String, plaf: String) -> Dictionary:
	return {"x0": x0, "x1": x1, "z0": z0, "z1": z1, "y": y, "h": h, "rects": [], "mur": mur, "sol": sol, "plaf": plaf,
		"baies": {"N": [], "S": [], "E": [], "O": []}, "trous": [], "trous_plaf": []}

## les axes d'un mur : [origine, direction, longueur, normale vers l'intérieur]
func _axe(p: Dictionary, m: String) -> Array:
	match m:
		"N": return [Vector3(p.x0, p.y, p.z0), Vector3(1, 0, 0), float(p.x1) - float(p.x0), Vector3(0, 0, 1)]
		"S": return [Vector3(p.x0, p.y, p.z1), Vector3(1, 0, 0), float(p.x1) - float(p.x0), Vector3(0, 0, -1)]
		"E": return [Vector3(p.x1, p.y, p.z0), Vector3(0, 0, 1), float(p.z1) - float(p.z0), Vector3(-1, 0, 0)]
	return [Vector3(p.x0, p.y, p.z0), Vector3(0, 0, 1), float(p.z1) - float(p.z0), Vector3(1, 0, 0)]

## ouvre une baie dans un mur : genre « porte » (on y passe), « fenetre », « vitrail », « passage » (secret)
func _baie(p: Dictionary, m: String, u: float, l: float, y0: float, y1: float, gr: String) -> void:
	(p.baies[m] as Array).append([u - l * 0.5, u + l * 0.5, y0, y1, gr])
	var a := _axe(p, m)
	if gr in ["porte", "passage"]:
		# le passage reste libre devant
		var c: Vector3 = a[0] + (a[1] as Vector3) * u + (a[3] as Vector3) * 0.65
		if gr == "porte": _occuper(p, c, Vector2(l + 0.3, 1.3) if m in ["N", "S"] else Vector2(1.3, l + 0.3))

func _occuper(p: Dictionary, c: Vector3, t: Vector2) -> void:
	(p.rects as Array).append(Rect2(c.x - t.x * 0.5, c.z - t.y * 0.5, t.x, t.y))

func _batir(p: Dictionary) -> void:
	_dalle(p, String(p.sol), float(p.y), Vector3.UP, p.trous)
	_dalle(p, String(p.plaf), float(p.y) + float(p.h), Vector3.DOWN, p.trous_plaf)
	for m in ["N", "S", "E", "O"]:
		var a := _axe(p, m)
		var o: Vector3 = a[0]; var d: Vector3 = a[1]; var L: float = a[2]; var n: Vector3 = a[3]
		var h: float = p.h
		var bs: Array = (p.baies[m] as Array).duplicate(); bs.sort_custom(func(q, r): return q[0] < r[0])
		var u := 0.0
		for b in bs:
			if String(b[4]) == "entree": continue          # la porte d'entrée est un vantail posé contre le mur
			_pan(String(p.mur), o, d, n, u, float(b[0]), 0.0, h)
			_pan(String(p.mur), o, d, n, float(b[0]), float(b[1]), 0.0, float(b[2]))
			_pan(String(p.mur), o, d, n, float(b[0]), float(b[1]), float(b[3]), h)
			if String(b[4]) in ["fenetre", "vitrail"]: _fenetre(o, d, n, b, h)
			u = float(b[1])
		_pan(String(p.mur), o, d, n, u, L, 0.0, h)
		# plinthe
		u = 0.0
		for b in bs + [[L, L, 0.0, 0.0, ""]]:
			if float(b[2]) > 0.05 and String(b[4]) != "": continue
			if float(b[0]) - u > 0.05:
				var q0 := o + d * u; var q1 := o + d * float(b[0])
				_bloc(_mt_bois(), (q0 + q1) * 0.5 + n * 0.015, Vector3(absf((q1 - q0).x) + 0.03 * absf(n.x), 0.13, absf((q1 - q0).z) + 0.03 * absf(n.z)), false)
			u = float(b[1])

func _mt_bois() -> String:
	return "wall_walnut#" + (_bois * 0.8).to_html(false)

## un pan de mur entre u0 et u1, y0 et y1 (épais de 20 cm vers l'extérieur pour les collisions)
func _pan(mt: String, o: Vector3, d: Vector3, n: Vector3, u0: float, u1: float, y0: float, y1: float) -> void:
	if u1 - u0 < 0.01 or y1 - y0 < 0.01: return
	var a := o + d * u0; var b := o + d * u1
	_rect(mt, a + Vector3(0, y0, 0), b + Vector3(0, y0, 0), b + Vector3(0, y1, 0), a + Vector3(0, y1, 0), n)
	var c := (a + b) * 0.5 - n * 0.1 + Vector3(0, (y0 + y1) * 0.5, 0)
	_solide(c, Vector3(absf(d.x) * (u1 - u0) + absf(n.x) * 0.2, y1 - y0, absf(d.z) * (u1 - u0) + absf(n.z) * 0.2))

## sol ou plafond, avec des trous rectangulaires (escaliers, trappes)
func _dalle(p: Dictionary, mt: String, y: float, n: Vector3, trous: Array) -> void:
	var xs := [float(p.x0), float(p.x1)]; var zs := [float(p.z0), float(p.z1)]
	for t: Rect2 in trous:
		xs.append_array([t.position.x, t.end.x]); zs.append_array([t.position.y, t.end.y])
	xs.sort(); zs.sort()
	for i in xs.size() - 1:
		for k in zs.size() - 1:
			var w: float = xs[i + 1] - xs[i]; var l: float = zs[k + 1] - zs[k]
			if w < 0.005 or l < 0.005: continue
			var c := Vector2((xs[i] + xs[i + 1]) * 0.5, (zs[k] + zs[k + 1]) * 0.5)
			var dedans := false
			for t: Rect2 in trous: if t.has_point(c): dedans = true
			if dedans: continue
			_rect(mt, Vector3(xs[i], y, zs[k]), Vector3(xs[i + 1], y, zs[k]), Vector3(xs[i + 1], y, zs[k + 1]), Vector3(xs[i], y, zs[k + 1]), n)
			_solide(Vector3(c.x, y - n.y * 0.1, c.y), Vector3(w, 0.2, l))

## fenêtre : un jour profond, un cadre à petits bois, une vitre qui luit (le jour) et sa lumière ; rideaux
func _fenetre(o: Vector3, d: Vector3, n: Vector3, b: Array, _h: float) -> void:
	var u0: float = b[0]; var u1: float = b[1]; var y0: float = b[2]; var y1: float = b[3]
	var vitrail := String(b[4]) == "vitrail"
	var prof := 0.28
	var a := o + d * u0; var e := o + d * u1
	var bas := Vector3(0, y0, 0); var haut := Vector3(0, y1, 0); var f := -n * prof
	var mt := "wall_plaster_white#e6dcc8" if not vitrail else "wall_stone"
	_rect(mt, a + bas, a + bas + f, a + haut + f, a + haut, d)
	_rect(mt, e + bas, e + bas + f, e + haut + f, e + haut, -d)
	_rect(_mt_bois() if not vitrail else mt, a + bas, e + bas, e + bas + f, a + bas + f, Vector3.UP)
	_rect(mt, a + haut, e + haut, e + haut + f, a + haut + f, Vector3.DOWN)
	_solide((a + e) * 0.5 + f + Vector3(0, (y0 + y1) * 0.5, 0), Vector3(absf(d.x) * (u1 - u0) + absf(n.x) * 0.1, y1 - y0, absf(d.z) * (u1 - u0) + absf(n.z) * 0.1))
	var jour := 1.0 - nuit
	var v := MeshInstance3D.new(); var q := QuadMesh.new(); q.size = Vector2(u1 - u0, y1 - y0); v.mesh = q
	var sm := ShaderMaterial.new(); sm.shader = load("res://shaders/vitre.gdshader")
	sm.set_shader_parameter("taille", q.size); sm.set_shader_parameter("vitrail", 1.0 if vitrail else 0.0)
	sm.set_shader_parameter("jour", jour); sm.set_shader_parameter("graine", _rng.randf())
	v.material_override = sm
	v.position = (a + e) * 0.5 + f * 0.9 + Vector3(0, (y0 + y1) * 0.5, 0)
	v.rotation.y = atan2(n.x, n.z); v.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(v)
	# la lumière du jour qui entre
	if _lum.size() < 14:
		var l := SpotLight3D.new()
		l.light_color = (Color(1.0, 0.93, 0.8) if not vitrail else Color(0.95, 0.85, 0.9)).lerp(Color(0.35, 0.45, 0.8), nuit)
		l.light_energy = (3.2 if not vitrail else 6.0) * (0.06 + 0.94 * jour); l.spot_range = 7.0 if not vitrail else 16.0; l.spot_angle = 52.0; l.spot_attenuation = 0.9; l.light_specular = 0.15; l.light_cull_mask = 0xFFFFF ^ COUCHE_GENS
		l.position = v.position + n * 0.1
		add_child(l); l.look_at_from_position(l.global_position, l.global_position + n * 1.0 + Vector3(0, -0.55, 0) + d * 0.15)
		if _ombres < 2 and not vitrail: l.shadow_enabled = true; _ombres += 1
	if not vitrail:
		for sg: float in [-1.0, 1.0]:
			var pc := (a + e) * 0.5 + d * ((u1 - u0) * 0.5 + 0.16) * sg + n * 0.1
			_poser("rideau", pc + Vector3(0, y0 - 0.25, 0), atan2(n.x, n.z), Vector3(0.45, (y1 - y0 + 0.5) / 2.4, 0.7), false, _tissu.lightened(0.25))

# ---------------------------------------------------------------- meubles
static func _modele(nom: String) -> PackedScene:
	if not _modeles.has(nom):
		var p := DOSSIER + nom + ".glb" if not "/" in nom else "res://assets/" + nom + ".glb"
		_modeles[nom] = load(p) if ResourceLoader.exists(p) else null
	return _modeles[nom]

static func boite(nom: String) -> AABB:
	if _boites.has(nom): return _boites[nom]
	var ps := _modele(nom)
	if ps == null: return AABB(Vector3(-0.3, 0, -0.3), Vector3(0.6, 0.6, 0.6))
	var n: Node3D = ps.instantiate()
	var bb := AABB(); var prem := true
	for mi in n.find_children("*", "MeshInstance3D", true, false):
		var xf := Transform3D.IDENTITY; var q: Node = mi
		while q != n and q is Node3D: xf = (q as Node3D).transform * xf; q = q.get_parent()
		xf = n.transform * xf
		var b: AABB = xf * (mi as MeshInstance3D).mesh.get_aabb()
		bb = b if prem else bb.merge(b); prem = false
	n.free()
	_boites[nom] = bb
	return bb

## pose un meuble : p = le point au sol sous son centre ; ech : échelle (nombre ou vecteur)
func _poser(nom: String, p: Vector3, yaw := 0.0, ech = 1.0, solide := true, teinte = null) -> Node3D:
	var ps := _modele(nom)
	if ps == null: return null
	var e: Vector3 = ech if ech is Vector3 else Vector3.ONE * float(ech)
	var bb := boite(nom)
	var n := Node3D.new(); add_child(n); n.position = p; n.rotation.y = yaw
	var m: Node3D = ps.instantiate(); n.add_child(m)
	m.scale = m.scale * e
	var c := bb.get_center() * e
	m.position += -Vector3(c.x, bb.position.y * e.y, c.z)
	nb_meubles += 1
	if teinte == null and nom in BOIS_CLAIR: teinte = _bois * 1.3
	if teinte != null: _teinter(m, teinte)
	if bb.size.y * e.y < 0.25:
		for mi in m.find_children("*", "GeometryInstance3D", true, false): (mi as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if solide and bb.size.y * e.y > 0.3:
		var t := bb.size * e
		_solide(p + Vector3(0, t.y * 0.5, 0), Vector3(t.x * 0.94, t.y, t.z * 0.94), null, yaw)
	return n

static var _teintes := {}
func _teinter(m: Node, c: Color) -> void:
	for mi in m.find_children("*", "MeshInstance3D", true, false):
		var g := mi as MeshInstance3D
		for i in g.mesh.get_surface_count():
			var b := g.mesh.surface_get_material(i) as BaseMaterial3D
			if b == null: continue
			var cle := "%d_%s" % [b.get_rid().get_id(), c.to_html(false)]
			if not _teintes.has(cle):
				var q := b.duplicate() as BaseMaterial3D; q.albedo_color = b.albedo_color * c; q.albedo_color.a = b.albedo_color.a
				_teintes[cle] = q
			g.set_surface_override_material(i, _teintes[cle])

func _libre_rect(p: Dictionary, r: Rect2) -> bool:
	if r.position.x < float(p.x0) - 0.02 or r.end.x > float(p.x1) + 0.02 or r.position.y < float(p.z0) - 0.02 or r.end.y > float(p.z1) + 0.02: return false
	for q: Rect2 in p.rects: if q.intersects(r): return false
	return true

## contre un mur, là où il y a de la place (pas devant une porte ; sous une fenêtre si le meuble est bas).
## u : position voulue (0..1 le long du mur), -1 : au hasard. Rend la position, ou INF si rien ne convient.
func _au_mur(p: Dictionary, m: String, nom: String, u := -1.0, ech := 1.0, solide := true, teinte = null) -> Vector3:
	var t := boite(nom).size * ech
	var a := _axe(p, m)
	var o: Vector3 = a[0]; var d: Vector3 = a[1]; var L: float = a[2]; var n: Vector3 = a[3]
	if t.x > L - 0.1: return Vector3.INF
	var u0 := t.x * 0.5 + 0.05; var u1 := L - t.x * 0.5 - 0.05
	var depart_u := (_rng.randf() if u < 0.0 else u) * (u1 - u0)
	var nb := int((u1 - u0) / 0.15) + 1
	for k in nb * 2:
		var s := depart_u + 0.15 * float((k + 1) / 2) * (1.0 if k % 2 == 0 else -1.0)
		if s < 0.0 or s > u1 - u0: continue
		var uc := u0 + s
		var gene := false
		for b in p.baies[m]:
			if uc + t.x * 0.5 > float(b[0]) - 0.1 and uc - t.x * 0.5 < float(b[1]) + 0.1:
				if String(b[4]) in ["porte", "passage", "entree"] or t.y > float(b[2]) - 0.02: gene = true
		if gene: continue
		var c := o + d * uc + n * (t.z * 0.5 + 0.04)
		var r := Rect2(c.x - t.x * 0.5, c.z - t.z * 0.5, t.x, t.z) if m in ["N", "S"] else Rect2(c.x - t.z * 0.5, c.z - t.x * 0.5, t.z, t.x)
		if not _libre_rect(p, r): continue
		(p.rects as Array).append(r.grow(0.04))
		_poser(nom, c, atan2(n.x, n.z), ech, solide, teinte)
		return c
	return Vector3.INF

## accroché au mur, à la hauteur y (tableaux, écus, appliques)
func _accrocher(p: Dictionary, m: String, nom: String, y: float, u := -1.0, ech := 1.0) -> Vector3:
	var t := boite(nom).size * ech
	var a := _axe(p, m); var L: float = a[2]
	for k in 24:
		var uc := (_rng.randf_range(0.5, L - 0.5) if u < 0.0 else u * L + 0.3 * float((k + 1) / 2) * (1.0 if k % 2 == 0 else -1.0))
		if uc < t.x * 0.5 or uc > L - t.x * 0.5: continue
		var gene := false
		for b in p.baies[m]:
			if uc + t.x * 0.5 > float(b[0]) - 0.35 and uc - t.x * 0.5 < float(b[1]) + 0.35 and y < float(b[3]) + 0.2: gene = true
		for q in p.get("accroches", []):
			if String(q[0]) == m and absf(float(q[1]) - uc) < (float(q[2]) + t.x) * 0.5 + 0.1 and absf(float(q[3]) - y) < 0.9: gene = true
		if gene: continue
		if not p.has("accroches"): p["accroches"] = []
		(p.accroches as Array).append([m, uc, t.x, y])
		var n: Vector3 = a[3]
		var c: Vector3 = a[0] + (a[1] as Vector3) * uc + n * (t.z * 0.5 + 0.01) + Vector3(0, y, 0)
		_poser(nom, c, atan2(n.x, n.z), ech, false)
		return c
	return Vector3.INF

## au milieu de la pièce : autour du point voulu, le premier endroit libre
func _au_sol(p: Dictionary, nom: String, c: Vector3, yaw := 0.0, ech := 1.0, marge := 0.1, solide := true, teinte = null) -> Vector3:
	var t := boite(nom).size * ech
	var w := absf(cos(yaw)) * t.x + absf(sin(yaw)) * t.z; var l := absf(sin(yaw)) * t.x + absf(cos(yaw)) * t.z
	for k in 40:
		var q := c + (Vector3.ZERO if k == 0 else Vector3(_rng.randf_range(-1, 1), 0, _rng.randf_range(-1, 1)) * (0.1 * k))
		var r := Rect2(q.x - w * 0.5, q.z - l * 0.5, w, l)
		var g := r.grow(maxf(marge, 0.1 - minf(w, l) * 0.5))
		if not _libre_rect(p, g): continue
		(p.rects as Array).append(r.grow(0.03))
		q.y = p.y
		_poser(nom, q, yaw, ech, solide, teinte)
		return q
	return Vector3.INF

## de petits objets posés sur un meuble (c : le centre du meuble, haut : hauteur du plateau)
func _dessus(c: Vector3, haut: float, larg: float, prof: float, noms: Array, nb := 3, yaw := 0.0) -> void:
	if c == Vector3.INF: return
	var b := Basis(Vector3.UP, yaw)
	for i in nb:
		var nom := String(noms[_rng.randi() % noms.size()])
		var x := lerpf(-larg * 0.5, larg * 0.5, (float(i) + 0.5) / float(nb)) + _rng.randf_range(-0.05, 0.05)
		_poser(nom, c + b * Vector3(x, 0, _rng.randf_range(-prof, prof) * 0.3) + Vector3(0, haut, 0), _rng.randf() * TAU, 1.0, false)

func _lumiere(c: Vector3, col: Color, e: float, portee: float, ombre := false) -> OmniLight3D:
	var l := OmniLight3D.new(); l.light_color = col; l.light_energy = e; l.omni_range = portee; l.omni_attenuation = 1.2
	l.position = c; l.light_cull_mask = 0xFFFFF ^ COUCHE_GENS; l.light_specular = 0.25; l.shadow_enabled = ombre; l.light_size = 0.08 if ombre else 0.0
	add_child(l); _lum.append(l); nb_lumieres += 1
	return l

const CHAUD := Color(1.0, 0.82, 0.6)

func _lustre(p: Dictionary, c: Vector3, nom := "lustre", ech := 1.0, e := 3.0) -> void:
	var t := boite(nom).size * ech
	var y: float = float(p.y) + float(p.h) - t.y
	_poser(nom, Vector3(c.x, y, c.z), 0.0, ech, false)
	_lumiere(Vector3(c.x, y + 0.15, c.z), CHAUD, e, 9.0 * maxf(1.0, ech), nb_lumieres < 3)

func _applique_mur(p: Dictionary, m: String, u := -1.0) -> void:
	var c := _accrocher(p, m, "applique", 1.55, u)
	if c == Vector3.INF: return
	var n: Vector3 = _axe(p, m)[3]
	_lumiere(c + n * 0.25 + Vector3(0, 0.75, 0), Color(1.0, 0.6, 0.3), 1.3, 5.5)
	_feu_son(c)

func _feu_son(c: Vector3) -> void:
	var mk := Marker3D.new(); mk.position = c; mk.add_to_group("feux"); add_child(mk)

func _tapis(p: Dictionary, c: Vector3, nom := "tapis", yaw := 0.0, ech := 1.3) -> void:
	_poser(nom, Vector3(c.x, float(p.y) + 0.005, c.z), yaw, Vector3(ech, 0.25, ech), false, _tissu.lightened(0.35))

## cheminée de pierre contre un mur : foyer ouvert, feu, manteau de bois, hotte jusqu'au plafond
func _cheminee(p: Dictionary, m: String, u: float) -> Vector3:
	var a := _axe(p, m); var n: Vector3 = a[3]; var d: Vector3 = a[1]; var L: float = a[2]
	var w := 1.7; var pr := 0.62
	for k in 30:
		var uc := clampf(u * L + 0.2 * float((k + 1) / 2) * (1.0 if k % 2 == 0 else -1.0), w * 0.5, L - w * 0.5)
		var gene := false
		for b in p.baies[m]: if uc + w * 0.5 > float(b[0]) - 0.1 and uc - w * 0.5 < float(b[1]) + 0.1: gene = true
		var c: Vector3 = a[0] + d * uc + n * (pr * 0.5)
		var tr := Vector2(w, pr) if m in ["N", "S"] else Vector2(pr, w)
		if gene or not _libre_rect(p, Rect2(c.x - tr.x * 0.5, c.z - tr.y * 0.5, tr.x, tr.y).grow(-0.03)): continue
		_occuper(p, c + n * 0.35, tr + (Vector2(0, 0.8) if m in ["N", "S"] else Vector2(0.8, 0)))
		var mt := "wall_brick_white#a69584"
		var bx := func(du: float, lw: float, y: float, hh: float, pp: float, mat_n: String, sol := true):
			var q: Vector3 = a[0] + d * (uc + du) + n * (pp * 0.5) + Vector3(0, y, 0)
			_bloc(mat_n, q, Vector3(absf(d.x) * lw + absf(n.x) * pp, hh, absf(d.z) * lw + absf(n.z) * pp), sol)
		bx.call(-0.65, 0.4, 0.0, 1.15, pr, mt); bx.call(0.65, 0.4, 0.0, 1.15, pr, mt)
		bx.call(0.0, 0.9, 0.0, 1.15, 0.06, "wall_brick_red#2e2622")
		bx.call(0.0, 1.7, 1.15, 0.3, pr, mt)
		bx.call(0.0, 1.95, 1.45, 0.09, pr + 0.14, _mt_bois())
		bx.call(0.0, 1.25, 1.54, float(p.h) - 1.54, pr * 0.72, mt)
		bx.call(0.0, 1.9, 0.0, 0.06, pr + 0.45, "wall_stone#8d8375", false)
		_poser("buches", c + Vector3(0, 0.07, 0), atan2(n.x, n.z), 0.42, false)
		_flamme(c + Vector3(-0.1, 0.28, 0), 0.5, _rng.randf()); _flamme(c + d * 0.15 + Vector3(0, 0.26, 0), 0.38, _rng.randf())
		_lumiere(c + n * 0.3 + Vector3(0, 0.65, 0), Color(1.0, 0.55, 0.25), 3.2, 7.5, _ombres < 3); _ombres += 1
		_dessus(c, 1.54, 1.4, 0.2, ["bougies", "lanterne", "herbes", "aiguiere", "horloge"], 3, atan2(n.x, n.z))
		return c
	return Vector3.INF

## un tableau peint au mur : cadre de bois et une image (paysages du jeu)
func _tableau(p: Dictionary, m: String, u := -1.0, t := Vector2(0.9, 0.6)) -> void:
	var a := _axe(p, m); var L: float = a[2]; var n: Vector3 = a[3]; var d: Vector3 = a[1]
	for k in 20:
		var uc := _rng.randf_range(0.7, L - 0.7) if u < 0.0 else u * L
		var gene := false
		for b in p.baies[m]: if uc + t.x * 0.5 > float(b[0]) - 0.4 and uc - t.x * 0.5 < float(b[1]) + 0.4: gene = true
		for q in p.get("accroches", []): if String(q[0]) == m and absf(float(q[1]) - uc) < (float(q[2]) + t.x) * 0.5 + 0.15: gene = true
		if gene:
			if u >= 0.0: return
			continue
		if not p.has("accroches"): p["accroches"] = []
		(p.accroches as Array).append([m, uc, t.x, 1.7])
		var c: Vector3 = a[0] + d * uc + Vector3(0, 1.75, 0)
		_bloc("wall_walnut#4a3420", c + n * 0.02 - Vector3(0, t.y * 0.5 + 0.05, 0), Vector3(absf(d.x) * (t.x + 0.1) + absf(n.x) * 0.04, t.y + 0.1, absf(d.z) * (t.x + 0.1) + absf(n.z) * 0.04), false)
		var v := MeshInstance3D.new(); var q := QuadMesh.new(); q.size = t; v.mesh = q
		var sm := ShaderMaterial.new(); sm.shader = load("res://shaders/toile_peinte.gdshader"); sm.set_shader_parameter("graine", _rng.randf() * 50.0)
		v.material_override = sm; v.position = c + n * 0.045; v.rotation.y = atan2(n.x, n.z); add_child(v)
		return

func _poutres(p: Dictionary, pas := 1.5) -> void:
	var nb := maxi(1, int((float(p.x1) - float(p.x0)) / pas))
	for k in range(1, nb):
		var x := lerpf(p.x0, p.x1, float(k) / float(nb))
		_bloc(_mt_bois(), Vector3(x, float(p.y) + float(p.h) - 0.18, (float(p.z0) + float(p.z1)) * 0.5), Vector3(0.16, 0.18, float(p.z1) - float(p.z0)), false)

## la porte par où l'on est entré : vantail, encadrement, et « E : sortir »
func _entree(p: Dictionary, x: float, l := 1.1, h := 2.2) -> void:
	_occuper(p, Vector3(x, p.y, float(p.z1) - 1.0), Vector2(l + 0.5, 2.0))
	var c := Vector3(x, p.y, float(p.z1) - 0.03)
	_bloc("wall_oak#" + (_bois * 0.9).to_html(false), c, Vector3(l, h, 0.06), false)
	for sg: float in [-1.0, 1.0]: _bloc(_mt_bois(), c + Vector3((l * 0.5 + 0.06) * sg, 0, 0), Vector3(0.12, h + 0.12, 0.12), false)
	_bloc(_mt_bois(), c + Vector3(0, h, 0), Vector3(l + 0.24, 0.12, 0.12), false)
	_bloc("fabric_leather", c + Vector3(0, 0, -0.75), Vector3(l, 0.02, 0.7), false)
	(p.baies.S as Array).append([x - float(p.x0) - l * 0.5 - 0.15, x - float(p.x0) + l * 0.5 + 0.15, 0.0, h + 0.15, "entree"])
	depart = origine + Vector3(x, float(p.y) + 0.1, float(p.z1) - 1.6)
	regard = Vector3(0, 0, -1)
	inter.append({"p": origine + Vector3(x, p.y, float(p.z1) - 0.4), "r": 1.35, "t": "sortir", "f": func(): sortie.emit()})

# ---------------------------------------------------------------- passages secrets
## derrière un mur : un meuble coulisse et découvre un couloir de brique qui mène à une salle cachée
func _secret_mur(p: Dictionary, m: String, nom := "biblio") -> bool:
	var a := _axe(p, m); var L: float = a[2]; var n: Vector3 = a[3]; var d: Vector3 = a[1]
	var ech := 1.3 if nom == "biblio" else 1.25
	var t := boite(nom).size * ech
	var l := 1.05
	for k in 40:
		var uc := _rng.randf_range(t.x * 0.5 + 0.1, L - t.x * 0.5 - 0.1)
		var gene := false
		for b in p.baies[m]: if absf(uc - (float(b[0]) + float(b[1])) * 0.5) < (float(b[1]) - float(b[0])) * 0.5 + 1.1: gene = true
		var sg := 1.0 if uc + t.x * 1.5 < L else -1.0          # de quel côté il coulisse
		if uc + sg * t.x * 1.5 < 0.0 or uc + sg * t.x * 1.5 > L: continue
		var c: Vector3 = a[0] + d * (uc + sg * t.x * 0.5) + n * (t.z * 0.5 + 0.03)
		var r2 := Vector2(t.x * 2.0, t.z) if m in ["N", "S"] else Vector2(t.z, t.x * 2.0)
		if gene or not _libre_rect(p, Rect2(c.x - r2.x * 0.5, c.z - r2.y * 0.5, r2.x, r2.y)): continue
		_occuper(p, c + n * 0.4, r2 + (Vector2(0, 0.8) if m in ["N", "S"] else Vector2(0.8, 0)))
		_baie(p, m, uc, l, 0.0, 2.1, "passage")
		var q: Vector3 = a[0] + d * uc + n * (t.z * 0.5 + 0.03)
		var av := _meuble_mobile(nom, q, atan2(n.x, n.z), ech)
		_salle_secrete(a[0] + d * uc, -n, l)
		secret = {"ouvert": false, "noeud": av, "vers": av.position + d * sg * (t.x + 0.08), "duree": 1.8}
		# l'indice : des rayures sur le plancher, et un courant d'air
		_bloc("floor_walnut#1c1610", q + d * sg * t.x * 0.55 + n * (t.z * 0.5 + 0.05), Vector3(absf(d.x) * t.x * 1.1 + absf(n.x) * 0.05, 0.006, absf(d.z) * t.x * 1.1 + absf(n.z) * 0.05), false)
		inter.append({"p": origine + q + n * 0.6, "r": 1.3, "t": "examiner " + ("la bibliothèque" if nom == "biblio" else "l'armoire"), "f": ouvrir_secret, "secret": true})
		return true
	return false

func _meuble_mobile(nom: String, q: Vector3, yaw: float, ech: float) -> AnimatableBody3D:
	var av := AnimatableBody3D.new(); av.sync_to_physics = false; add_child(av); av.position = q; av.rotation.y = yaw
	var n := _poser(nom, Vector3.ZERO, 0.0, ech, false); remove_child(n); av.add_child(n)
	var t := boite(nom).size * ech
	_solide(Vector3(0, t.y * 0.5, 0), t, av)
	return av

func ouvrir_secret() -> void:
	if secret.is_empty() or bool(secret.ouvert): return
	secret.ouvert = true
	var tw := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(secret.noeud, "position", secret.vers, float(secret.duree))
	for i in inter.size():
		if (inter[i] as Dictionary).get("secret", false): inter.remove_at(i); break
	secret_ouvert.emit()

signal secret_ouvert

## le couloir puis la salle cachée, dans la direction dir (horizontale) depuis l'ouverture o
func _salle_secrete(o: Vector3, dir: Vector3, l: float) -> void:
	var mt := "wall_brick_red#6e5c50"; var ms := "floor_concrete#6a615a"
	var g := Vector3(-dir.z, 0, dir.x)
	var Lc := _rng.randf_range(2.5, 4.5); var h := 2.3
	var a := o - g * (l * 0.5); var b := o + g * (l * 0.5); var f := dir * Lc; var up := Vector3(0, h, 0)
	_rect(ms, a, b, b + f, a + f, Vector3.UP); _rect(mt, a + up, b + up, b + f + up, a + f + up, Vector3.DOWN)
	_rect(mt, a, a + f, a + f + up, a + up, g); _rect(mt, b, b + f, b + f + up, b + up, -g)
	var tl := func(w: float, q: float) -> Vector3: return Vector3(absf(g.x) * w + absf(dir.x) * q, 0, absf(g.z) * w + absf(dir.z) * q)
	var mid := o + f * 0.5
	_solide(mid - Vector3(0, 0.1, 0), (tl.call(l, Lc) as Vector3) + Vector3(0, 0.2, 0))
	_solide(mid + Vector3(0, h + 0.1, 0), (tl.call(l, Lc) as Vector3) + Vector3(0, 0.2, 0))
	for sg: float in [-1.0, 1.0]: _solide(mid + g * (l * 0.5 + 0.1) * sg + Vector3(0, h * 0.5, 0), (tl.call(0.2, Lc) as Vector3) + Vector3(0, h, 0))
	_poser("toile", a + f * 0.3 + Vector3(0, h - 1.0, 0) + g * 0.06, atan2(g.x, g.z), 0.8, false)
	# la salle
	var W := _rng.randf_range(4.2, 5.6); var P := _rng.randf_range(4.0, 5.2)
	var c := o + f + dir * (P * 0.5)
	var ex := absf(g.x) * W + absf(dir.x) * P; var ez := absf(g.z) * W + absf(dir.z) * P
	var s := _piece(c.x - ex * 0.5, c.x + ex * 0.5, c.z - ez * 0.5, c.z + ez * 0.5, o.y, 2.9, mt, ms, mt)
	var retour: String = {Vector3(0, 0, -1): "S", Vector3(0, 0, 1): "N", Vector3(1, 0, 0): "O", Vector3(-1, 0, 0): "E"}[dir.round()]
	var ax := _axe(s, retour)
	_baie(s, retour, (o - (ax[0] as Vector3)).dot(ax[1]), l, 0.0, h, "porte")
	_batir(s)
	_meubler_secret(s, retour)

func _oppose(m: String) -> String: return {"N": "S", "S": "N", "E": "O", "O": "E"}[m]
func _cotes(m: String) -> Array: return ["E", "O"] if m in ["N", "S"] else ["N", "S"]
func _centre(p: Dictionary) -> Vector3: return Vector3((float(p.x0) + float(p.x1)) * 0.5, p.y, (float(p.z0) + float(p.z1)) * 0.5)

func _coffre(p: Dictionary, m: String, nom := "coffre", ech := 1.2) -> void:
	var c := _au_mur(p, m, nom, 0.5, ech)
	if c == Vector3.INF: return
	coffres.append(origine + c)

func _meubler_secret(p: Dictionary, entree: String) -> void:
	var fond := _oppose(entree); var co := _cotes(entree); var c := _centre(p)
	_coffre(p, fond)
	match _rng.randi() % 4:
		0:    # la cachette d'un trésor
			def["secret_nom"] = "une salle au trésor"
			_au_sol(p, "pieces", c + Vector3(0.8, 0, 0.4), 0.0, 1.4, 0.05, false); _au_sol(p, "pieces", c - Vector3(0.9, 0, 0.2), 1.0, 1.0, 0.05, false)
			_au_mur(p, co[0], "tonneau"); _au_mur(p, co[0], "jarre"); _au_mur(p, co[1], "caisse2"); _au_mur(p, co[1], "armure"); _au_mur(p, fond, "bourse", -1.0, 1.3, false)
			_lumiere(c + Vector3(0, 1.6, 0), Color(1.0, 0.8, 0.45), 2.2, 6.0)
		1:    # un laboratoire interdit
			def["secret_nom"] = "un laboratoire interdit"
			var t := _au_mur(p, co[0], "alchimie"); _dessus(t, 0.95, 1.4, 0.2, ["potion", "flacon", "bougies", "grimoire"], 4)
			_au_mur(p, co[1], "rouleaux"); _au_mur(p, co[1], "cranes"); _au_sol(p, "chaudron", c, 0.0, 0.8)
			_au_mur(p, fond, "cristaux", -1.0, 1.6, false)
			_lumiere(c + Vector3(0, 1.4, 0), Color(0.6, 0.4, 1.0), 2.4, 6.5)
		2:    # une crypte oubliée
			def["secret_nom"] = "une crypte oubliée"
			_au_sol(p, "tombeau", c, 0.0 if entree in ["N", "S"] else PI * 0.5, 0.75); _au_mur(p, co[0], "statue", -1.0, 0.85); _au_mur(p, co[1], "statue", -1.0, 0.85); _au_sol(p, "os", c + Vector3(1.2, 0, 1.0), 0.6, 0.8, 0.0, false)
			for sg in co: _accrocher(p, sg, "ecu", 1.5, 0.3)
			_lumiere(c + Vector3(0, 1.8, 0), Color(0.45, 0.65, 1.0), 2.0, 6.5)
		_:    # un cabinet de lecture secret
			def["secret_nom"] = "un cabinet secret"
			_tapis(p, c); var b := _au_sol(p, "bureau", c, 0.0, 1.0); _dessus(b, 0.76, 1.0, 0.3, ["grimoire", "carte", "bougies", "chope"], 3)
			_au_mur(p, co[0], "biblio"); _au_mur(p, co[0], "biblio"); _au_mur(p, co[1], "rouleaux"); _au_mur(p, co[1], "armure")
			_lumiere(c + Vector3(0, 1.6, 0), CHAUD, 2.2, 6.0)
	_poser("toile", Vector3(float(p.x0) + 0.05, float(p.y) + float(p.h) - 1.0, float(p.z0) + 0.5), PI * 0.5, 0.9, false)
	_applique_mur(p, entree)

## sous le sol : ce qui cache l'escalier (tapis et trappe, autel) glisse, et des marches descendent à la crypte
func _secret_sol(p: Dictionary, c: Vector3, nom: String, ech := 1.0) -> void:
	var w := 1.2; var L := 3.6; var desc := 3.0          # le trou s'ouvre vers -z
	var tr := Rect2(c.x - w * 0.5, c.z - L * 0.5, w, L)
	(p.trous as Array).append(tr)
	_occuper(p, c, Vector2(w + 0.5, L + 1.6))
	var y: float = p.y
	# marches : on descend de +z vers -z
	var nm := 12; var mt := "wall_stone#8a8078"
	var run := L + 0.9
	for k in nm:
		var z := c.z + L * 0.5 - run * (float(k) + 0.5) / nm
		_bloc(mt, Vector3(c.x, y - desc - 0.2, z), Vector3(w, desc + 0.2 - desc * float(k + 1) / nm, run / nm), false)
	_rampe_i(Vector3(c.x, y, c.z + L * 0.5), Vector3(c.x, y - desc, c.z + L * 0.5 - run), w)
	for sg: float in [-1.0, 1.0]:
		var n := Vector3(-sg, 0, 0); var x := c.x + sg * w * 0.5
		_rect(mt, Vector3(x, y - desc, c.z + L * 0.5), Vector3(x, y - desc, c.z + L * 0.5 - run), Vector3(x, y, c.z + L * 0.5 - run), Vector3(x, y, c.z + L * 0.5), n)
		_solide(Vector3(x + sg * 0.1, y - desc * 0.5 - 0.1, c.z + L * 0.5 - run * 0.5), Vector3(0.2, desc - 0.2, run))
	# linteau au bout du trou
	_rect(mt, Vector3(c.x - w * 0.5, y - 0.75, c.z - L * 0.5), Vector3(c.x + w * 0.5, y - 0.75, c.z - L * 0.5), Vector3(c.x + w * 0.5, y, c.z - L * 0.5), Vector3(c.x - w * 0.5, y, c.z - L * 0.5), Vector3(0, 0, 1))
	_rect(mt, Vector3(c.x - w * 0.5, y - 0.75, c.z - L * 0.5), Vector3(c.x + w * 0.5, y - 0.75, c.z - L * 0.5), Vector3(c.x + w * 0.5, y - 0.75, c.z - L * 0.5 - 0.9), Vector3(c.x - w * 0.5, y - 0.75, c.z - L * 0.5 - 0.9), Vector3.DOWN)
	_salle_secrete(Vector3(c.x, y - desc, c.z + L * 0.5 - run), Vector3(0, 0, -1), w)
	# le couvercle
	var av := AnimatableBody3D.new(); av.sync_to_physics = false; add_child(av); av.position = Vector3(c.x, y, c.z)
	_solide(Vector3(0, 0.0, 0), Vector3(w + 0.1, 0.06, L + 0.1), av)
	var pl := MeshInstance3D.new(); var bm := BoxMesh.new(); bm.size = Vector3(w + 0.1, 0.05, L + 0.1); pl.mesh = bm
	var mp: StandardMaterial3D = matiere("floor_walnut" if nom == "tapis_long" else "wall_stone").duplicate(); mp.uv1_scale = Vector3(1.5, 3, 1); pl.material_override = mp; av.add_child(pl)
	var dec := _poser(nom, Vector3(0, 0.03, 0), 0.0, Vector3(0.75, 0.25, 1.25) if nom == "tapis_long" else ech, false, _tissu.lightened(0.35) if nom == "tapis_long" else null)
	remove_child(dec); av.add_child(dec)
	if nom != "tapis_long":
		var t := boite(nom).size * ech; _solide(Vector3(0, t.y * 0.5, 0), t, av)
	secret = {"ouvert": false, "noeud": av, "vers": av.position + Vector3(w + 0.35, 0.02, 0), "duree": 2.2}
	inter.append({"p": origine + Vector3(c.x, y, c.z + (0.0 if nom == "tapis_long" else 1.0)), "r": 1.5, "t": "soulever le tapis" if nom == "tapis_long" else "examiner l'autel", "f": ouvrir_secret, "secret": true})

func _rampe_i(a: Vector3, b: Vector3, w: float) -> void:
	var d := b - a; var L := d.length(); var z := d / L
	var x := Vector3.UP.cross(z).normalized(); var y := z.cross(x).normalized()
	var cs := CollisionShape3D.new(); var bx := BoxShape3D.new(); bx.size = Vector3(w, 0.4, L + 0.1)
	cs.shape = bx; cs.transform = Transform3D(Basis(x, y, z), (a + b) * 0.5 - y * 0.2)
	corps_i.add_child(cs)

# ---------------------------------------------------------------- habitants du lieu
func _quelquun(c: Vector3, yaw: float, nom_role: String, lignes: Array, commerce = null) -> void:
	if c == Vector3.INF: return
	var f := _rng.randf() < 0.5
	var pr: Array = PRENOMS_F if f else PRENOMS_H
	var look := {"model": "fille" if f else "homme", "cheveux": Actor.HAIRS[_rng.randi() % Actor.HAIRS.size()], "yeux": Actor.EYES[_rng.randi() % Actor.EYES.size()],
		"haut": Actor.CLOTHES[_rng.randi() % Actor.CLOTHES.size()], "bas": Actor.CLOTHES[_rng.randi() % Actor.CLOTHES.size()], "taille": _rng.randf_range(0.95, 1.05), "marque": "aucune"}
	if f: look["coiffure"] = ["", "fille_mi", "vita"][_rng.randi() % 3]; look["tenue"] = ["", "aventuriere", "legere", "veste_f"][_rng.randi() % 4]
	else: look["tenue"] = ["", "courte", "manteau"][_rng.randi() % 3]
	var nom := String(pr[_rng.randi() % pr.size()])
	if commerce == null and String(def.get("rumeur", "")) != "" and not def.has("rumeur_dite"):
		lignes = lignes + [String(def.rumeur)]; def["rumeur_dite"] = true
	var d := {"id": String(def.id) + "_h%d" % gens.size(), "n": nom + (", " + nom_role if nom_role != "" else ""), "r": "habitant", "x": 0.0, "z": 0.0, "a": yaw, "look": look, "lignes": lignes}
	if commerce != null: d["commerce"] = commerce
	var h := Habitants.Habitant.new(); add_child(h); h.setup(d, Vector3.ZERO)
	h.position = c; h.cap = yaw; h.acteur.rotation.y = yaw
	gens.append(h)
	_solide(c + Vector3(0, 0.85, 0), Vector3(0.45, 1.7, 0.45))
	inter.append({"p": origine + c, "r": 2.1, "t": "parler à %s" % nom, "h": h})

const PAROLES := [["Oh, de la visite ! Entre, entre, fais comme chez toi.", "Il fait meilleur ici que dehors, pas vrai ?"],
	["Bonjour ! Tu es mage, toi ? Ça se voit tout de suite.", "Mon grand-père disait que cette maison avait ses petits secrets… Je n'ai jamais rien trouvé."],
	["Essuie tes pieds avant d'entrer, s'il te plaît !", "Je plaisante. Bienvenue !"], ["Je préparais le repas. Tu as faim ?", "Les aventures, ça creuse !"]]

# ---------------------------------------------------------------- maisons et boutiques
func _maison_int() -> void:
	var W := clampf(float(bat.get("l", 9.0)) - 0.5, 7.6, 13.0); var D := clampf(float(bat.get("p", 8.0)) - 0.5, 6.8, 10.5)
	var h := 3.1
	var boutique := genre != "maison"
	var murs: Array = ["wall_plaster_white#e9dfca", "wall_plaster_white#e2c69a", "wall_plaster_white#d3dbd0", "wall_plaster_white#e3cabb"]
	var mur: String = murs[_rng.randi() % murs.size()]
	var sol: String = ["floor_oak#a5876a", "floor_walnut#7d6a58", "floor_oak_herringbone"][_rng.randi() % 3]
	if genre in ["forge", "boulangerie"]: sol = "wall_stone#7f766a" if genre == "forge" else "floor_tile"
	if genre == "forge": mur = "wall_brick_white#96897c"
	var deux := int(bat.get("etages", 1)) >= 2
	var plaf := "floor_oak#82694f"
	# une cloison : la grande pièce d'un côté, la petite de l'autre
	var cloison := W >= 8.8 and genre in ["maison", "boulangerie", "tailleur", "alchimiste"]
	var cote := 1.0 if _rng.randf() < 0.5 else -1.0
	var xc := cote * (W * 0.5 - clampf(W * 0.36, 3.0, 4.2)) if cloison else cote * W * 0.5
	var x0 := -W * 0.5; var x1 := W * 0.5
	var a := _piece(x0 if cote > 0.0 else xc, xc if cote > 0.0 else x1, -D * 0.5, D * 0.5, 0.0, h, mur, sol, plaf)
	var b := {}
	var mc := "E" if cote > 0.0 else "O"           # mur de la cloison, vu de la grande pièce
	if cloison:
		b = _piece(xc + 0.14 if cote > 0.0 else x0, x1 if cote > 0.0 else xc - 0.14, -D * 0.5, D * 0.5, 0.0, h, mur, "floor_tile" if genre == "maison" else sol, plaf)
		var zp := D * 0.5 * _rng.randf_range(0.1, 0.5)
		_baie(a, mc, zp + D * 0.5, 1.0, 0.0, 2.15, "porte"); _baie(b, _oppose(mc), zp + D * 0.5, 1.0, 0.0, 2.15, "porte")
		for sg: float in [-1.0, 1.0]: _bloc(_mt_bois(), Vector3(xc + 0.07 * cote, 0, zp + 0.5 * sg), Vector3(0.2, 2.2, 0.1))
		_bloc(_mt_bois(), Vector3(xc + 0.07 * cote, 2.12, zp), Vector3(0.2, 0.14, 1.1), false)
		_bloc(_mt_bois(), Vector3(xc + 0.07 * cote, -0.02, zp), Vector3(0.16, 0.025, 1.0))
	# l'entrée et les fenêtres
	var ca := _centre(a)
	_entree(a, clampf(ca.x + _rng.randf_range(-0.8, 0.8), float(a.x0) + 1.0, float(a.x1) - 1.0))
	var pieces := [a] + ([b] if cloison else [])
	for p in pieces:
		var L := float(p.x1) - float(p.x0)
		var xe: float = depart.x - origine.x
		for k in maxi(1, int(L / 2.6)):
			var u := L * (float(k) + 0.5) / float(maxi(1, int(L / 2.6)))
			if p == a and absf(float(p.x0) + u - xe) < 1.5: continue
			_baie(p, "S", u, 1.0, 0.95, 2.3, "fenetre")
	var exterieur := _oppose(mc)
	if D > 7.0: _baie(a, exterieur, D * 0.55, 1.0, 0.95, 2.3, "fenetre")
	if cloison: _baie(b, mc, D * 0.4, 1.0, 0.95, 2.3, "fenetre")
	# l'escalier, le long du mur du fond
	var haut := {}
	if deux:
		var le := 4.3; var w := 1.05
		var xs := float(a.x0) + 0.02 if cote > 0.0 else float(a.x1) - 0.02
		var s := 1.0 if cote > 0.0 else -1.0                 # on monte vers la cloison
		if float(a.x1) - float(a.x0) >= le + 0.9:
			var tr := Rect2(minf(xs + s * 1.1, xs + s * le), -D * 0.5, le - 1.1, w)
			(a.trous_plaf as Array).append(tr)
			_occuper(a, Vector3(xs + s * (le * 0.5 - 0.3), 0, -D * 0.5 + w * 0.5), Vector2(le + 0.8, w + 0.1))
			_occuper(a, Vector3(xs + s * 0.75, 0, -D * 0.5 + w + 0.6), Vector2(1.6, 1.3))     # le pied de l'escalier reste dégagé
			_occuper(a, Vector3(xs + s * 0.75, 0, -D * 0.5 + w + 1.7), Vector2(0.9, 1.2))
			var nm := 16; var hm := (h + 0.25) / nm
			for k in nm:
				_bloc(_mt_bois(), Vector3(xs + s * (0.35 + (le - 0.35) * (float(k) + 0.5) / nm), 0.0 if k < 7 else hm * float(k) - 0.25, -D * 0.5 + w * 0.5), Vector3((le - 0.35) / nm, hm * float(k + 1) - (0.0 if k < 7 else hm * float(k) - 0.25), w), false)
			_rampe_i(Vector3(xs + s * 0.3, 0, -D * 0.5 + w * 0.5), Vector3(xs + s * le, h + 0.25, -D * 0.5 + w * 0.5), w)
			haut = {"tr": tr, "s": s, "xs": xs, "le": le, "w": w}
	# un passage secret dans une maison sur cinq (et toujours s'il est demandé : essais, captures)
	var veut_secret: bool = _rng.randf() < (0.2 if not boutique else 0.35) or bool(def.get("force_secret", false))
	var fait := false
	if veut_secret:
		if _rng.randf() < 0.6 or genre == "bibliotheque":
			for m in ([exterieur] if haut.size() > 0 else ["N", exterieur]):
				if _secret_mur(a, m, "biblio" if _rng.randf() < 0.7 else "armoire"): fait = true; break
		if not fait and cloison: fait = _secret_mur(b, "N", "armoire" if genre == "maison" else "biblio")
		if not fait and D > 7.2 and haut.is_empty():
			_secret_sol(a, Vector3(ca.x + 0.5, 0, ca.z - 0.7), "tapis_long"); fait = true
	match genre:
		"maison": _salon(a, exterieur, mc); if cloison: _cuisine(b, mc)
		"taverne": _taverne(a, exterieur, mc)
		"boulangerie": _boulangerie(a, b, exterieur, mc)
		"forge": _forge(a, exterieur, mc)
		"alchimiste": _alchimiste(a, b, exterieur, mc)
		"bibliotheque": _bibliotheque(a, exterieur, mc)
		"tailleur": _tailleur(a, b, exterieur, mc)
		_: _atelier(a, exterieur, mc)
	for p in pieces: _batir(p); _poutres(p)
	a_etage = haut.size() > 0
	if a_etage: _etage(haut, x0, x1, D, h, mur)

func _salon(p: Dictionary, ext: String, mc: String) -> void:
	var c := _centre(p)
	var seul := not (_rng.randf() < 2.0 and mc == "") and float(p.x1) - float(p.x0) > 7.0
	_cheminee(p, ext if _rng.randf() < 0.5 else mc, 0.35)
	if _rng.randf() < 0.75 or secret.is_empty(): _tapis(p, c)
	var t := _au_sol(p, "table", c, 0.0, 1.05, 0.25)
	if t != Vector3.INF:
		_dessus(t, 0.79, 1.3, 0.5, ["pain", "fromage", "chope", "vin", "panier", "bougies", "herbes", "pomme", "lanterne"], 4)
		for q in [Vector3(-0.45, 0, 0.68), Vector3(0.45, 0, 0.68), Vector3(-0.45, 0, -0.68), Vector3(0.45, 0, -0.68)]:
			_au_sol(p, "chaise", t + q, 0.0 if q.z < 0.0 else PI, 1.0, -0.2, true)
	_au_mur(p, mc, "sofa" if _rng.randf() < 0.4 else "fauteuil", 0.7, 1.0, true, _tissu.lightened(0.45))
	_au_mur(p, ext, "fauteuil", 0.6, 1.0, true, _tissu.lightened(0.45))
	var cm := _au_mur(p, "N", "commode"); _dessus(cm, 0.8, 0.7, 0.25, ["lanterne", "aiguiere", "herbes", "grimoire", "horloge"], 2)
	_au_mur(p, "N", "biblio"); _au_mur(p, mc, "biblio", -1.0, 1.15); _au_mur(p, "S", "plante", -1.0, 0.9, false); _au_mur(p, ext, "corbeille", -1.0, 1.0, false)
	var cs := _au_mur(p, "S", "commode"); _dessus(cs, 0.8, 0.7, 0.25, ["lanterne", "aiguiere", "herbes", "grimoire"], 2, PI)
	_au_mur(p, ext, "buches", -1.0, 0.6); _au_mur(p, mc, "plante", -1.0, 0.95, false); _au_mur(p, "S", "tonneau2", -1.0, 0.8); _au_mur(p, "N", "jarre", -1.0, 0.9)
	if _rng.randf() < 0.3: _au_mur(p, "N", "piano")
	elif _rng.randf() < 0.3: _au_sol(p, "harpe", c + Vector3(-1.8, 0, 1.6), 0.6, 1.0)
	if seul:
		var k := _au_mur(p, mc, "cuisine", 0.1); _dessus(k, 0.84, 0.7, 0.2, ["cocotte", "pain"], 2); _au_mur(p, mc, "cuisine", 0.1)
	_tableau(p, "N"); _tableau(p, mc); _tableau(p, ext, -1.0, Vector2(0.55, 0.7))
	_accrocher(p, "N", "horloge", 1.9)
	_lustre(p, c + Vector3(0, 0, 0.3), "lustre", 0.75, 2.6)
	if _rng.randf() < 0.6: _quelquun(_place(p, c + Vector3(1.2, 0, 1.3)), _rng.randf_range(-0.6, 0.6), "", PAROLES[_rng.randi() % PAROLES.size()])

## une place libre pour quelqu'un
func _place(p: Dictionary, c: Vector3) -> Vector3:
	for k in 60:
		var q := c + Vector3(_rng.randf_range(-1, 1), 0, _rng.randf_range(-1, 1)) * (0.06 * k)
		if _libre_rect(p, Rect2(q.x - 0.4, q.z - 0.4, 0.8, 0.8)):
			_occuper(p, q, Vector2(0.8, 0.8)); q.y = p.y
			return q
	return Vector3.INF

func _cuisine(p: Dictionary, mc: String) -> void:
	var c := _centre(p); var inte := _oppose(mc)
	var f := _au_mur(p, "N", "four", 0.15, 0.95)
	if f != Vector3.INF:
		_flamme(f + Vector3(0, 0.45, 0.45), 0.25, 0.3); _lumiere(f + Vector3(0, 0.8, 1.0), Color(1.0, 0.55, 0.25), 1.6, 4.5)
	for k in 3:
		var q := _au_mur(p, mc, "cuisine", 0.3 + 0.1 * k); _dessus(q, 0.84, 0.8, 0.2, ["cocotte", "pain", "fromage", "jarre", "chope", "gateau", "herbes"], 2, -PI * 0.5)
	_accrocher(p, mc, "etagere", 1.6, 0.25); _accrocher(p, mc, "etagere", 1.6, 0.75)
	var t := _au_sol(p, "treteaux", c + Vector3(0, 0, 0.3), PI * 0.5 if float(p.x1) - float(p.x0) < 3.6 else 0.0, 0.85, 0.2)
	_dessus(t, 0.66, 0.5, 0.3, ["panier", "pain", "pomme", "fromage"], 2)
	_au_mur(p, "N", "tonneau"); _au_mur(p, inte, "sac"); _au_mur(p, "S", "caisse"); _au_mur(p, inte, "seau", -1.0, 1.0, false); _au_mur(p, "S", "balai", -1.0, 0.9, false)
	_lumiere(c + Vector3(0, float(p.h) - 0.7, 0), CHAUD, 1.6, 6.0); _poser("lanterne", c + Vector3(0, float(p.h) - 0.75, 0), 0.0, 1.5, false)

func _etage(e: Dictionary, x0: float, x1: float, D: float, h: float, mur: String) -> void:
	var y := h + 0.25
	var p := _piece(x0, x1, -D * 0.5, D * 0.5, y, 2.7, mur, "floor_oak#a98c6e", "wall_oak#8f7558")
	var tr: Rect2 = e.tr
	(p.trous as Array).append(tr)
	_occuper(p, Vector3(tr.get_center().x, y, tr.get_center().y), tr.size + Vector2(0.2, 0.2))
	# on débouche au bout du trou
	var s: float = e.s
	_occuper(p, Vector3(float(e.xs) + s * (float(e.le) + 0.7), y, -D * 0.5 + 0.6), Vector2(1.6, 1.5))
	_occuper(p, Vector3(float(e.xs) + s * (float(e.le) + 0.6), y, -D * 0.5 + 1.8), Vector2(1.3, 1.4))
	# garde-corps
	var zg := tr.end.y + 0.04
	_bloc(_mt_bois(), Vector3(tr.get_center().x, y + 0.85, zg), Vector3(tr.size.x, 0.07, 0.07)); _solide(Vector3(tr.get_center().x, y + 0.5, zg), Vector3(tr.size.x, 1.0, 0.06))
	for k in int(tr.size.x / 0.35) + 1: _bloc(_mt_bois(), Vector3(tr.position.x + 0.04 + k * 0.35, y, zg), Vector3(0.05, 0.86, 0.05), false)
	var xb := tr.position.x if s > 0.0 else tr.end.x
	_bloc(_mt_bois(), Vector3(xb, y + 0.85, tr.get_center().y), Vector3(0.07, 0.07, tr.size.y)); _solide(Vector3(xb, y + 0.5, tr.get_center().y), Vector3(0.06, 1.0, tr.size.y))
	_bloc("floor_oak#82694f", Vector3(tr.get_center().x, y - 0.25, tr.end.y + 0.01), Vector3(tr.size.x, 0.25, 0.02), false)
	_bloc("floor_oak#82694f", Vector3(tr.end.x if s > 0.0 else tr.position.x, y - 0.25, tr.get_center().y), Vector3(0.02, 0.25, tr.size.y), false)
	_bloc("floor_oak#82694f", Vector3(xb, y - 0.25, tr.get_center().y), Vector3(0.02, 0.25, tr.size.y), false)
	# une cloison entre deux chambres si c'est assez grand
	var W := x1 - x0
	for u: float in ([0.25, 0.75] if W > 6.0 else [0.5]): _baie(p, "S", W * u, 1.0, 0.85, 2.1, "fenetre")
	_baie(p, "E", D * 0.6, 0.9, 0.85, 2.1, "fenetre"); _baie(p, "O", D * 0.6, 0.9, 0.85, 2.1, "fenetre")
	var c := _centre(p)
	var teinte := _tissu.lightened(0.5)
	for m in ["E", "O"]:
		var l := _au_mur(p, m, "lit_grand" if m == "E" and W > 8.0 and genre != "taverne" else "lit", 0.9, 0.95, true, null if m == "E" else teinte)
		if l == Vector3.INF: continue
		var cv := _au_mur(p, m, "chevet", 0.55); _dessus(cv, 0.57, 0.1, 0.1, ["bougies", "lanterne", "grimoire"], 1)
	if genre == "taverne": _au_mur(p, "S", "lit", 0.5, 0.95, true, teinte)
	_au_mur(p, "E", "armoire", 0.2); _au_mur(p, "O", "armoire", 0.2); _au_mur(p, "S", "commode"); _au_mur(p, "N", "miroir"); _au_mur(p, "S", "corbeille", -1.0, 1.0, false)
	var b := _au_mur(p, "S", "bureau"); _dessus(b, 0.76, 1.0, 0.3, ["grimoire", "carte", "bougies"], 2)
	_tapis(p, c + Vector3(0, 0, 0.6), "tapis_long", PI * 0.5, 0.9)
	_au_mur(p, "N", "biblio"); _tableau(p, "E", -1.0, Vector2(0.6, 0.45)); _tableau(p, "O", -1.0, Vector2(0.6, 0.45)); _tableau(p, "N")
	for sg: float in ([-1.0, 1.0] if W > 8.0 else [0.0]):
		var q := c + Vector3(sg * W * 0.24, 0, 0.4)
		_lumiere(q + Vector3(0, 2.0, 0), CHAUD, 2.2, 8.0); _poser("lanterne", q + Vector3(0, 1.95, 0), 0.0, 1.6, false)
	var tb := _au_sol(p, "gueridon", c + Vector3(-0.6, 0, 1.2), 0.3, 0.9, 0.3); _dessus(tb, 0.72, 0.3, 0.2, ["chope", "grimoire", "bougies"], 1)
	if tb != Vector3.INF: _au_sol(p, "fauteuil", tb + Vector3(1.2, 0, 0.1), -PI * 0.5, 1.0, 0.0, true, _tissu.lightened(0.45)); _au_sol(p, "chaise", tb + Vector3(-0.75, 0, 0), PI * 0.5, 1.0, 0.0)
	_au_mur(p, "N", "commode"); _au_mur(p, "S", "plante", -1.0, 0.9, false); _au_mur(p, "N", "plante", -1.0, 0.9, false); _au_mur(p, "S", "caisse2", -1.0, 0.9); _au_mur(p, "E", "biblio"); _au_mur(p, "O", "commode")
	_batir(p); _poutres(p, 1.8)

func _taverne(p: Dictionary, ext: String, mc: String) -> void:
	var c := _centre(p); var prix := 20
	# le comptoir, le tavernier derrière, ses tonneaux et ses bouteilles
	var xm := float(p.x1) - 1.9 if mc == "E" else float(p.x0) + 1.9
	var z := float(p.z0) + (2.3 if float(p.z1) - float(p.z0) > 6.0 else 1.9)
	var q := _au_sol(p, "comptoir", Vector3(xm, 0, z + 0.9), 0.0, 1.0, 0.0, true, _bois * 1.5)
	if q != Vector3.INF:
		_dessus(q, 1.1, 1.5, 0.3, ["chope", "vin", "chope", "fromage", "bougies"], 4)
		_quelquun(q + Vector3(0, 0, -0.85), 0.0, "aubergiste", ["Bienvenue !"], {"type": "auberge", "nom": "Auberge"})
		_occuper(p, q + Vector3(0, 0, -0.9), Vector2(2.2, 1.0))
		for k in 3: _au_sol(p, "tabouret", q + Vector3(-0.6 + 0.6 * k, 0, 0.8), PI, 1.0, -0.1)
	_au_mur(p, "N", "clefs", 0.9 if mc == "E" else 0.1, 0.8); _au_mur(p, mc, "tonneau", 0.02); _au_mur(p, mc, "tonneau2", 0.1); _au_mur(p, mc, "tonneau", 0.2)
	_cheminee(p, ext, 0.3)
	for k in 5:
		var t := _au_sol(p, "gueridon" if _rng.randf() < 0.3 else "treteaux", c + Vector3(_rng.randf_range(-2.5, 2.5), 0, _rng.randf_range(-0.5, 2.3)), 0.0, 0.9, 0.55)
		if t == Vector3.INF: continue
		_dessus(t, 0.7, 1.0, 0.3, ["chope", "chope", "pain", "fromage", "vin", "bougies", "carte"], 4)
		_au_sol(p, "chaise", t + Vector3(-0.35, 0, 0.62), PI, 1.0, -0.25); _au_sol(p, "chaise", t + Vector3(0.35, 0, -0.62), 0.0, 1.0, -0.25)
	_au_mur(p, "S", "piano", -1.0, 1.0, true); _au_mur(p, ext, "tonneau"); _au_mur(p, mc, "caisse2"); _au_mur(p, "S", "plante", -1.0, 1.0, false); _au_mur(p, mc, "biblio"); _au_mur(p, "N", "tonneau2"); _accrocher(p, "N", "ecu", 1.6); _tableau(p, ext); _tableau(p, "N")
	_applique_mur(p, "N"); _applique_mur(p, mc)
	_lustre(p, c, "lustre", 1.0, 3.4)
	_quelquun(_place(p, c + Vector3(-1.0, 0, 1.6)), 1.0, "", ["À la tienne, mage !", "On raconte que le patron a une réserve secrète… Mais chut, je ne t'ai rien dit."])

func _boulangerie(p: Dictionary, b: Dictionary, ext: String, mc: String) -> void:
	var c := _centre(p)
	var q := _au_sol(p, "comptoir", c + Vector3(0, 0, -0.5), 0.0, 1.0, 0.1, true, _bois * 1.6)
	if q != Vector3.INF:
		_dessus(q, 1.1, 1.6, 0.3, ["pain", "gateau", "pain", "panier"], 5)
		_quelquun(q + Vector3(0, 0, -0.85), 0.0, "boulanger" if false else "à la boulangerie", ["Tout juste sorti du four !"], {"type": "objets", "nom": "Boulangerie"})
		_occuper(p, q + Vector3(0, 0, -0.9), Vector2(2.2, 1.0))
	var k := b if not b.is_empty() else p
	var f := _au_mur(k, "N", "four", 0.3, 1.1)
	if f != Vector3.INF: _flamme(f + Vector3(0, 0.5, 0.5), 0.3, 0.3); _lumiere(f + Vector3(0, 0.8, 1.1), Color(1.0, 0.55, 0.25), 2.2, 5.5, true)
	for m in [ext, mc]:
		var t := _au_mur(p, m, "treteaux"); _dessus(t, 0.78, 1.2, 0.3, ["pain", "pain", "gateau", "panier"], 5, PI * 0.5)
		_accrocher(p, m, "etagere", 1.5); _accrocher(p, m, "etagere", 1.9)
	for m in ["S", mc, "N"]: _au_mur(k, m, "sac"); _au_mur(k, m, "sac"); _au_mur(k, m, "buches")
	if not b.is_empty():
		var t := _au_sol(b, "treteaux", _centre(b), PI * 0.5, 0.9, 0.2); _dessus(t, 0.7, 0.3, 0.6, ["pain", "panier"], 2)
		_lumiere(_centre(b) + Vector3(0, 2.3, 0), CHAUD, 1.6, 6.0)
	_lustre(p, c, "lustre", 0.7, 2.8); _tableau(p, "N"); _au_mur(p, "S", "plante", -1.0, 0.9, false)

func _forge(p: Dictionary, ext: String, mc: String) -> void:
	var c := _centre(p)
	var f := _cheminee(p, ext, 0.4)
	_au_sol(p, "enclume", (f if f != Vector3.INF else c) + Vector3(1.7 if ext == "O" else -1.7, 0, 0), 0.5, 1.0, 0.2)
	_au_sol(p, "trempe", c + Vector3(0, 0, 1.0), 0.0, 0.8, 0.2)
	for m in ["N", mc, "N"]: _au_mur(p, m, "ratelier"); _au_mur(p, m, "armure")
	_au_mur(p, mc, "outils"); _au_mur(p, "S", "tonneau"); _au_mur(p, "S", "buches"); _au_mur(p, "S", "caisse2")
	for m in ["N", mc, "N", mc]: _accrocher(p, m, "ecu" if _rng.randf() < 0.5 else "epee", 1.9)
	var t := _au_sol(p, "treteaux", c + Vector3(0.3, 0, -0.9), 0.0, 1.0, 0.2); _dessus(t, 0.78, 1.1, 0.2, ["marteau", "lanterne"], 1)
	_quelquun(_place(p, c + Vector3(1.0, 0, 0.3)), 0.2, "à la forge", ["Le fer n'attend pas !"], {"type": "equipement", "nom": "Forge"})
	_lustre(p, c, "lustre", 0.8, 2.6); _applique_mur(p, "N"); _applique_mur(p, mc)

func _alchimiste(p: Dictionary, b: Dictionary, ext: String, mc: String) -> void:
	var c := _centre(p)
	var q := _au_sol(p, "comptoir", c, 0.0, 1.0, 0.1, true, _bois * 1.3)
	if q != Vector3.INF:
		_dessus(q, 1.1, 1.6, 0.3, ["potion", "flacon", "potion", "balance", "grimoire"], 6)
		_quelquun(q + Vector3(0, 0, -0.85), 0.0, "alchimiste", ["Ne touche pas au flacon vert."], {"type": "objets", "nom": "Alchimie"})
		_occuper(p, q + Vector3(0, 0, -0.9), Vector2(2.2, 1.0))
	for m in ["N", ext, mc]: _au_mur(p, m, "rouleaux"); _au_mur(p, m, "biblio")
	for m in ["N", ext, mc]: _accrocher(p, m, "etagere", 1.7)
	var k := b if not b.is_empty() else p
	var t := _au_mur(k, "N", "alchimie"); _dessus(t, 0.95, 1.5, 0.2, ["potion", "flacon", "flacon", "bougies"], 5)
	_au_sol(k, "chaudron", _centre(k), 0.0, 0.85); _lumiere(_centre(k) + Vector3(0, 1.3, 0), Color(0.45, 1.0, 0.6), 1.8, 5.0)
	_au_mur(k, "S", "cristaux", -1.0, 1.5, false); _au_mur(k, mc, "jarre"); _au_mur(k, mc, "rune"); _au_mur(p, "S", "plante", -1.0, 0.9, false)
	_tapis(p, c + Vector3(0, 0, 1.3)); _lustre(p, c, "lustre", 0.75, 2.6); _applique_mur(p, "N")

func _bibliotheque(p: Dictionary, ext: String, mc: String) -> void:
	var c := _centre(p)
	for m in ["N", ext, mc]:
		for k in 7: _au_mur(p, m, "biblio", float(k) / 6.0, 1.15)
	_tapis(p, c, "tapis", 0.0, 1.8)
	var t := _au_sol(p, "table", c, 0.0, 1.2, 0.3); _dessus(t, 0.9, 1.6, 0.5, ["grimoire", "grimoire", "carte", "lanterne", "grimoire"], 6)
	if t != Vector3.INF:
		for q in [Vector3(-0.5, 0, 0.75), Vector3(0.5, 0, 0.75), Vector3(0, 0, -0.75)]: _au_sol(p, "chaise2", t + q, 0.0 if q.z < 0.0 else PI, 1.0, -0.25, true, _bois * 1.4)
	_au_sol(p, "lutrin", c + Vector3(2.0, 0, 0.6), -0.6, 1.0); _au_sol(p, "fauteuil", c + Vector3(-2.1, 0, 1.4), 0.8, 1.0, 0.1, true, _tissu.lightened(0.45)); _au_mur(p, "S", "rouleaux")
	_lustre(p, c, "lustre", 0.9, 3.2)
	_quelquun(_place(p, c + Vector3(1.4, 0, -1.2)), 0.3, "bibliothécaire", ["Chut… Ici, on parle tout bas.", "Certains livres de cette maison n'ont jamais été ouverts. Et d'autres… n'en sont pas vraiment."])

func _tailleur(p: Dictionary, b: Dictionary, ext: String, mc: String) -> void:
	var c := _centre(p)
	_tapis(p, c, "tapis", 0.0, 1.6)
	var t := _au_sol(p, "table", c + Vector3(0, 0, -0.4), 0.0, 1.1, 0.3)
	if t != Vector3.INF:
		for k in 5: _bloc(["fabric_velvet", "fabric_linen", "fabric_boucle", "fabric_velvet#5577cc", "fabric_linen#ffd090"][k], t + Vector3(-0.7 + 0.35 * k, 0.825, _rng.randf_range(-0.1, 0.1)), Vector3(0.3, 0.06 + 0.03 * (k % 3), 0.45), false)
	for m in ["N", ext, mc]:
		_au_mur(p, m, "armoire"); _au_mur(p, m, "miroir")
		# rouleaux d'étoffe dressés contre le mur
		var q := _au_mur(p, m, "corbeille")
		if q != Vector3.INF:
			for k in 3: _bloc(["fabric_velvet", "fabric_linen", "fabric_boucle"][k], q + Vector3(-0.1 + 0.1 * k, 0.15, 0.0), Vector3(0.09, 1.0 + 0.15 * k, 0.09), false)
	_au_mur(p, "S", "commode"); _au_mur(p, "S", "plante", -1.0, 0.9, false); _tableau(p, "N"); _tableau(p, mc)
	_quelquun(_place(p, c + Vector3(1.3, 0, 0.9)), 0.0, "à la couture", ["Cette coupe t'irait à merveille."], {"type": "equipement", "nom": "Couture"})
	_lustre(p, c, "lustre", 0.75, 3.0)
	if not b.is_empty():
		_au_mur(b, "N", "lit", 0.5, 0.95, true, _tissu.lightened(0.5)); _au_mur(b, mc, "commode"); _au_mur(b, mc, "armoire"); _tapis(b, _centre(b), "tapis", PI * 0.5, 0.9)
		_lumiere(_centre(b) + Vector3(0, 2.2, 0), CHAUD, 1.6, 6.0)

func _atelier(p: Dictionary, ext: String, mc: String) -> void:
	var c := _centre(p)
	for k in 2:
		var t := _au_sol(p, "treteaux", c + Vector3(-1.3 + 2.6 * k, 0, 0.1), 0.0, 1.1, 0.3)
		if t != Vector3.INF: _bloc("timber_grey_oak", t + Vector3(0, 0.86, 0), Vector3(1.5, 0.05, 0.25), false); _dessus(t, 0.91, 0.8, 0.1, ["lanterne", "seau"], 1)
	for m in ["N", mc, ext]: _au_mur(p, m, "outils"); _au_mur(p, m, "buches"); _au_mur(p, m, "caisse")
	for k in 6: _bloc("timber_grey_oak#c4a27c", Vector3(float(p.x0) + 0.35, 0.05 * k, float(p.z1) - 1.6), Vector3(0.3 + 0.02 * k, 0.045, 2.2), k == 0)
	_au_mur(p, "S", "barre"); _au_mur(p, mc, "tonneau2"); _au_mur(p, "N", "chaise"); _au_mur(p, "N", "commode"); _au_mur(p, "S", "foin")
	_cheminee(p, ext, 0.7); _lustre(p, c, "lustre", 0.8, 2.8)
	_quelquun(_place(p, c + Vector3(0, 0, 1.3)), 0.0, "menuisier", ["Attention aux copeaux !", "Un bon tiroir, c'est celui qu'on ne voit pas. Une bonne porte aussi, d'ailleurs…"])

# ---------------------------------------------------------------- grands bâtiments
func _colonnade(mt: String, x: float, z0: float, z1: float, nb: int, y: float, h: float, r := 0.4) -> void:
	for k in nb:
		var c := Vector3(x, y, lerpf(z0, z1, float(k) / maxf(nb - 1, 1)))
		_bloc(mt, c, Vector3(r * 2.6, 0.5, r * 2.6)); _bloc(mt, c + Vector3(0, h - 0.5, 0), Vector3(r * 2.8, 0.5, r * 2.8), false)
		for a in 8:
			var a0 := TAU * a / 8.0; var a1 := TAU * (a + 1) / 8.0
			var p0 := c + Vector3(cos(a0) * r, 0.5, sin(a0) * r); var p1 := c + Vector3(cos(a1) * r, 0.5, sin(a1) * r)
			var up := Vector3(0, h - 1.0, 0); var n := Vector3(cos((a0 + a1) * 0.5), 0, sin((a0 + a1) * 0.5))
			_rect(mt, p0, p1, p1 + up, p0 + up, n)
		_solide(c + Vector3(0, h * 0.5, 0), Vector3(r * 2.0, h, r * 2.0))

## la guilde de Magnélia : c'est chez nous (l'emblème, et ce qu'on y dit)
func _notre() -> bool: return genre == "guilde" and bool(def.get("notre", false))

func _banniere(p: Vector3, yaw: float, w: float, h: float) -> void:
	var v := MeshInstance3D.new(); var q := QuadMesh.new(); q.size = Vector2(w, h); v.mesh = q
	var m: StandardMaterial3D = matiere("fabric_velvet").duplicate(); m.uv1_scale = Vector3(w * 3.0, h * 3.0, 1); m.albedo_color = Color(0.72, 0.6, 0.45) if _notre() or genre == "palais" else Color(_tissu.r / 0.68, _tissu.g / 0.18, _tissu.b / 0.28) * 0.7; m.cull_mode = BaseMaterial3D.CULL_DISABLED
	v.material_override = m; v.position = p; v.rotation.y = yaw; add_child(v)
	var e := MeshInstance3D.new(); var q2 := QuadMesh.new(); q2.size = Vector2(w, w) * 0.72; e.mesh = q2
	var m2 := StandardMaterial3D.new(); m2.albedo_color = Color(1.0, 0.8, 0.35); m2.roughness = 0.5
	if _notre(): m2.albedo_texture = load("res://assets/ui/marque.png"); m2.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	else:
		# ailleurs que chez nous : un simple losange d'or évidé
		q2.size = Vector2(w, w) * 0.34; e.rotation.z = PI * 0.25
	e.material_override = m2; e.position = p + Basis(Vector3.UP, yaw) * Vector3(0, h * 0.08, 0.02); e.rotation.y = yaw; add_child(e)
	if not _notre():
		var f := MeshInstance3D.new(); var q3 := QuadMesh.new(); q3.size = q2.size * 0.66; f.mesh = q3; f.material_override = m; f.rotation = e.rotation
		f.position = e.position + Basis(Vector3.UP, yaw) * Vector3(0, 0, 0.01); add_child(f)

func _hauts_vitraux(p: Dictionary, murs: Array, pas: float, l: float, y0: float, y1: float, gr := "vitrail") -> void:
	for m in murs:
		var L: float = _axe(p, m)[2]; var nb := maxi(1, int(L / pas))
		for k in nb: _baie(p, m, L * (float(k) + 0.5) / nb, l, y0, y1, gr)

func _guilde_int() -> void:
	var W := 22.0; var D := 17.0; var h := 7.5
	var p := _piece(-W * 0.5, W * 0.5, -D * 0.5, D * 0.5, 0.0, h, "wall_plaster_white#e2cba4", "floor_oak#9c7f62", "floor_oak#6a543f")
	_entree(p, 0.0, 2.2, 3.0)
	for m in ["S", "E", "O"]: _hauts_vitraux(p, [m], 4.4, 1.4, 3.9, 6.2, "fenetre")
	_colonnade("wall_walnut#" + (_bois * 0.8).to_html(false), -6.2, -5.5, 5.5, 4, 0.0, h, 0.28); _colonnade("wall_walnut#" + (_bois * 0.8).to_html(false), 6.2, -5.5, 5.5, 4, 0.0, h, 0.28)
	for x: float in [-6.2, 6.2]:
		for z: float in [-5.5, -1.83, 1.83, 5.5]: _occuper(p, Vector3(x, 0, z), Vector2(0.9, 0.9))
	# l'estrade du fond et l'emblème
	_bloc("floor_oak#8a6e50", Vector3(0, 0, -D * 0.5 + 1.4), Vector3(8.0, 0.35, 2.8)); _occuper(p, Vector3(0, 0, -D * 0.5 + 1.6), Vector2(8.4, 3.4))
	_banniere(Vector3(0, 4.6, -D * 0.5 + 0.06), 0.0, 3.2, 4.2)
	for x: float in [-5.5, 5.5]: _banniere(Vector3(x, 4.4, -D * 0.5 + 0.06), 0.0, 1.5, 3.4)
	_poser("trone", Vector3(0, 0.35, -D * 0.5 + 0.9), 0.0, 1.0); _poser("harpe", Vector3(-2.6, 0.35, -D * 0.5 + 1.0), 0.5, 1.1); _poser("piano", Vector3(2.7, 0.35, -D * 0.5 + 0.9), 0.0)
	# le bar, à droite
	var xb := W * 0.5 - 2.4
	for k in 3:
		_poser("comptoir", Vector3(xb, 0, -2.2 + 2.0 * k), -PI * 0.5, 1.0, true, _bois * 1.5)
		_dessus(Vector3(xb, 0, -2.2 + 2.0 * k), 1.1, 1.5, 0.3, ["chope", "vin", "chope", "fromage", "gateau", "lanterne"], 4, -PI * 0.5)
		_poser("tabouret", Vector3(xb - 1.0, 0, -2.5 + 2.0 * k), PI * 0.5); _poser("tabouret", Vector3(xb - 1.0, 0, -1.7 + 2.0 * k), PI * 0.5)
	_occuper(p, Vector3(xb + 0.4, 0, -0.2), Vector2(4.2, 6.6))
	for k in 5: _poser("tonneau" if k % 2 == 0 else "tonneau2", Vector3(W * 0.5 - 0.45, 0, -2.6 + 0.75 * k), 0.0)
	_poser("clefs", Vector3(W * 0.5 - 0.2, 0.0, 2.3), -PI * 0.5, 1.0)
	_quelquun(Vector3(xb + 1.0, 0, -0.2), -PI * 0.5, "au comptoir de la guilde", ["Bienvenue à la maison !", "Les quêtes sont dehors, près de la porte. Ici, on mange, on boit, et on casse des chaises.", "Le maître cache quelque chose derrière ses livres, j'en suis sûre."] if _notre() else ["Une marque de Drakaina Tail ? Ici, c'est %s." % String(def.get("lieu", "chez nous")), "Assieds-toi, bois un coup, mais ne touche pas à notre bibliothèque. Surtout pas au bout de l'étagère…"])
	# le tableau des demandes, à gauche
	_bloc("wall_oak#806444", Vector3(-W * 0.5 + 0.06, 1.0, 2.2), Vector3(0.08, 1.7, 3.4), false)
	for k in 15: _bloc("fabric_linen#%s" % ["fff3d0", "ffe8b8", "fffbe8"][k % 3], Vector3(-W * 0.5 + 0.11, 1.15 + 0.5 * (k / 5) + _rng.randf() * 0.08, 0.9 + 0.65 * (k % 5)), Vector3(0.01, 0.36, 0.28), false)
	_tapis(p, Vector3(0, 0, D * 0.5 - 2.6), "tapis", 0.0, 2.2)
	for sg: float in [-1.0, 1.0]:
		_poser("sofa", Vector3(sg * 7.9, 0, 6.2), -PI * 0.5 * sg, 1.0, true, _tissu.lightened(0.3)); _occuper(p, Vector3(sg * 7.9, 0, 6.2), Vector2(1.4, 2.6))
	# les grandes tables
	_secret_mur(p, "O", "biblio")
	_cheminee(p, "O", 0.3)
	for x: float in [-3.6, 0.0, 3.6]:
		for z: float in [-2.9, -0.2, 2.5]:
			var t := _au_sol(p, "treteaux", Vector3(x, 0, z), 0.0, 1.35, 0.1)
			if t == Vector3.INF: continue
			_dessus(t, 1.03, 1.9, 0.4, ["chope", "pain", "fromage", "vin", "panier", "bougies", "chope", "carte"], 6)
			for sg: float in [-1.0, 1.0]: _au_sol(p, "banc_long", t + Vector3(0, 0, 0.85 * sg), 0.0, 0.52, -0.2)
	for m in ["N", "O", "E", "S"]: _applique_mur(p, m, 0.12); _applique_mur(p, m, 0.88)
	for m in ["N", "N", "S", "S", "O"]: _au_mur(p, m, "armure"); _au_mur(p, m, "biblio"); _au_mur(p, m, "plante", -1.0, 1.1)
	for k in 6: _accrocher(p, ["N", "O", "S"][k % 3], "ecu" if k % 2 == 0 else "epee", 2.3)
	_lustre(p, Vector3(-3, 0, 0), "lustre", 1.7, 5.0); _lustre(p, Vector3(3, 0, 0), "lustre", 1.7, 5.0); _lustre(p, Vector3(0, 0, 4.5), "lustre", 1.4, 3.5)
	_quelquun(_place(p, Vector3(-4.5, 0, 3.6)), 2.0, "mage de la guilde", ["Encore une journée à user les bancs ! Et toi, quelle quête aujourd'hui ?", "Montre-leur de quoi Drakaina Tail est capable !"] if _notre() else ["Tiens, quelqu'un de Drakaina Tail. Vous avez encore démoli une place, paraît-il ?", "Un jour, on réglera ça aux Grands Jeux !"])
	_quelquun(_place(p, Vector3(2.0, 0, 3.4)), -0.5, "mage de la guilde", ["Tu as vu la taille de ce lustre ? Il est tombé trois fois ce mois-ci."])
	_batir(p); _poutres(p, 2.8)

func _eglise_int() -> void:
	var grande := genre == "cathedrale" or int(bat.get("grande", 1)) == 1
	var W := 18.0 if genre == "cathedrale" else (13.0 if grande else 9.5); var D := 34.0 if genre == "cathedrale" else (22.0 if grande else 15.0); var h := 13.0 if genre == "cathedrale" else (9.0 if grande else 7.0)
	var p := _piece(-W * 0.5, W * 0.5, -D * 0.5, D * 0.5, 0.0, h, "wall_stone", "floor_tile" if not grande else "wall_stone#a89a86", "wall_stone#b5a890")
	_entree(p, 0.0, 2.4, 3.2)
	_hauts_vitraux(p, ["E", "O"], 4.2, 1.5, 2.6, h - 2.0); _baie(p, "N", W * 0.5, W * 0.3, 4.2, h - 1.2, "vitrail")
	var xc := W * 0.5 - 2.4
	var nb := int(D / 4.2)
	for x: float in [-xc, xc]:
		_colonnade("wall_stone#cfc3ac", x, -D * 0.5 + 3.0, D * 0.5 - 3.0, nb, 0.0, h, 0.42)
		for k in nb: _occuper(p, Vector3(x, 0, lerpf(-D * 0.5 + 3.0, D * 0.5 - 3.0, float(k) / maxf(nb - 1, 1))), Vector2(1.3, 1.3))
	# nervures de la voûte
	for k in nb: _bloc("wall_stone#cfc3ac", Vector3(0, h - 0.35, lerpf(-D * 0.5 + 3.0, D * 0.5 - 3.0, float(k) / maxf(nb - 1, 1))), Vector3(W, 0.35, 0.4), false)
	# l'allée, les bancs
	_rect("fabric_velvet#7d1c20", Vector3(-0.7, 0.012, -D * 0.5 + 4.5), Vector3(0.7, 0.012, -D * 0.5 + 4.5), Vector3(0.7, 0.012, D * 0.5 - 1.5), Vector3(-0.7, 0.012, D * 0.5 - 1.5), Vector3.UP)
	var z := D * 0.5 - 4.0; var lb := xc - 1.7
	while z > -D * 0.5 + 7.5:
		for sg: float in [-1.0, 1.0]:
			var c := Vector3(sg * (0.95 + lb * 0.5), 0, z); var mb := "wall_walnut#" + (_bois * 0.8).to_html(false)
			_bloc(mb, c + Vector3(0, 0.42, 0), Vector3(lb, 0.06, 0.42)); _bloc(mb, c + Vector3(0, 0.45, 0.2), Vector3(lb, 0.55, 0.05), false)
			for s2: float in [-1.0, 1.0]: _bloc(mb, c + Vector3(s2 * (lb * 0.5 - 0.03), 0, 0), Vector3(0.06, 0.95, 0.5), false)
			_solide(c + Vector3(0, 0.45, 0), Vector3(lb, 0.9, 0.5))
		z -= 1.25
	# le chœur : un autel qui cache la crypte, deux anges, des cierges
	_secret_sol(p, Vector3(0, 0, -D * 0.5 + 3.4), "autel", 1.15)
	_dessus_mobile(["bougies", "aiguiere", "bougies"], 1.18)
	for sg: float in [-1.0, 1.0]:
		_poser("statue_anges", Vector3(sg * (W * 0.5 - 1.5), 0, -D * 0.5 + 1.4), 0.0, 1.0); _occuper(p, Vector3(sg * (W * 0.5 - 1.5), 0, -D * 0.5 + 1.4), Vector2(2.6, 1.6))
		_poser("brasero", Vector3(sg * 1.9, 0, -D * 0.5 + 2.6), 0.0, 1.0); _flamme(Vector3(sg * 1.9, 1.1, -D * 0.5 + 2.6), 0.6, _rng.randf())
		_lumiere(Vector3(sg * 1.9, 1.8, -D * 0.5 + 2.8), Color(1.0, 0.65, 0.35), 2.4, 8.0, true)
		for k in nb - 1:
			if k % 2 == 0: _au_mur(p, "E" if sg > 0.0 else "O", ["statue", "gisant", "bougies"][_rng.randi() % 3], (float(k) + 1.0) / nb, 1.2)
	_au_sol(p, "lutrin", Vector3(1.6, 0, -D * 0.5 + 5.6), 0.0, 1.1)
	for k in 2: _lustre(p, Vector3(0, 0, lerpf(-D * 0.2, D * 0.25, k)), "lustre", 1.7, 4.5)
	for m in ["E", "O"]: for u: float in [0.25, 0.5, 0.75]: _applique_mur(p, m, u)
	_quelquun(Vector3(-1.7, 0, -D * 0.5 + 5.8), 0.2, "qui veille ici", ["Que la lumière te guide, mage.", "On dit que les bâtisseurs ont laissé une crypte sous nos pieds. L'autel est bien lourd, pourtant…"])
	_batir(p)

## des objets posés sur ce qui cache le passage : ils bougent avec lui
func _dessus_mobile(noms: Array, y: float) -> void:
	for i in noms.size():
		var n := _poser(String(noms[i]), Vector3(-0.5 + 0.5 * i, y, 0), 0.0, 1.0, false); remove_child(n); (secret.noeud as Node).add_child(n)

func _mairie_int() -> void:
	var W := 18.0; var D := 14.0; var h := 5.2
	var p := _piece(-W * 0.5, W * 0.5, -D * 0.5, D * 0.5, 0.0, h, "wall_plaster_white#e6d9bc", "floor_oak_herringbone", "wall_plaster_white#ece4d4")
	_entree(p, 0.0, 2.0, 2.9); _hauts_vitraux(p, ["S", "E", "O"], 3.6, 1.3, 1.1, 3.9, "fenetre")
	for x: float in [-5.0, 5.0]:
		_colonnade("wall_stone#d8ccb6", x, -4.5, 4.5, 3, 0.0, h, 0.35)
		for z: float in [-4.5, 0.0, 4.5]: _occuper(p, Vector3(x, 0, z), Vector2(1.1, 1.1))
	_secret_mur(p, "N", "biblio")
	for k in 2: _poser("comptoir", Vector3(-1.0 + 2.0 * k, 0, 1.6), 0.0, 1.0, true, _bois * 1.5)
	_occuper(p, Vector3(0, 0, 1.2), Vector2(4.4, 2.2)); _dessus(Vector3(0, 0, 1.6), 1.1, 3.2, 0.3, ["grimoire", "carte", "bougies", "balance", "lanterne"], 5)
	_quelquun(Vector3(0, 0, 0.7), 0.0, "à l'accueil", ["Hôtel de ville, bonjour ! Pour les plaintes contre les mages, prenez un ticket.", "Ah, vous ÊTES un mage. Alors… essayez de ne rien casser."])
	# la table du conseil
	_tapis(p, Vector3(0, 0, -3.0), "tapis", 0.0, 2.2)
	for k in 2: _poser("table", Vector3(-1.0 + 2.0 * k, 0, -3.0), 0.0, Vector3(1.12, 1.0, 1.3))
	_dessus(Vector3(0, 0, -3.0), 0.76, 3.4, 0.5, ["carte", "grimoire", "bougies", "aiguiere", "chope"], 6)
	for k in 4:
		for sg: float in [-1.0, 1.0]: _poser("chaise2", Vector3(-1.5 + 1.0 * k, 0, -3.0 + 0.95 * sg), 0.0 if sg < 0.0 else PI, 1.1, true, _tissu.lightened(0.4))
	_occuper(p, Vector3(0, 0, -3.0), Vector2(5.0, 3.0))
	_poser("trone", Vector3(-3.1, 0, -3.0), PI * 0.5, 0.75, true, Color(0.8, 0.7, 0.6))
	_cheminee(p, "E", 0.3)
	for m in ["N", "N", "E", "O", "O", "S", "S"]: _au_mur(p, m, "biblio"); _au_mur(p, m, "plante" if _rng.randf() < 0.5 else "olivier"); _au_mur(p, m, "fauteuil", -1.0, 1.0, true, _tissu.lightened(0.45))
	for m in ["N", "N", "E", "O"]: _tableau(p, m, -1.0, Vector2(1.3, 0.9))
	_accrocher(p, "N", "horloge", 3.0, 0.5, 2.0)
	_lustre(p, Vector3(0, 0, -3.0), "lustre_cristal", 1.3, 6.0); _lustre(p, Vector3(0, 0, 3.4), "lustre_cristal", 1.3, 6.0)
	for sg: float in [-7.0, 7.0]: _lustre(p, Vector3(sg, 0, 0), "lustre", 1.0, 4.5)
	_batir(p)

func _palais_int() -> void:
	var W := 22.0; var D := 36.0; var h := 10.0
	var p := _piece(-W * 0.5, W * 0.5, -D * 0.5, D * 0.5, 0.0, h, "wall_stone#dccdae", "floor_tile", "wall_plaster_white#eee4ce")
	_entree(p, 0.0, 2.8, 3.8); _hauts_vitraux(p, ["E", "O"], 5.0, 1.8, 2.8, 8.2); _baie(p, "N", W * 0.5, 5.0, 4.5, 9.0, "vitrail")
	for x: float in [-7.0, 7.0]:
		_colonnade("wall_stone#e6dac0", x, -14.0, 14.0, 7, 0.0, h, 0.55)
		for k in 7:
			_occuper(p, Vector3(x, 0, -14.0 + 28.0 * k / 6.0), Vector2(1.7, 1.7))
			if k < 6: _banniere(Vector3(x, 6.6, -14.0 + 28.0 * (k + 0.5) / 6.0), PI * 0.5 if x < 0.0 else -PI * 0.5, 1.7, 3.6)
	_rect("fabric_velvet#7d1c20", Vector3(-1.5, 0.012, -D * 0.5 + 5.0), Vector3(1.5, 0.012, -D * 0.5 + 5.0), Vector3(1.5, 0.012, D * 0.5 - 2.0), Vector3(-1.5, 0.012, D * 0.5 - 2.0), Vector3.UP)
	# le trône sur ses marches
	for k in 4: _bloc("wall_stone#e6dac0", Vector3(0, 0.18 * k, -D * 0.5 + 2.6 - 0.2 * k), Vector3(8.0 - 0.8 * k, 0.18, 5.2 - 0.8 * k))
	_occuper(p, Vector3(0, 0, -D * 0.5 + 2.6), Vector2(8.6, 5.8))
	_poser("trone", Vector3(0, 0.72, -D * 0.5 + 1.4), 0.0, 1.5); _poser("trone", Vector3(-1.9, 0.72, -D * 0.5 + 1.4), 0.15, 1.1)
	for sg: float in [-1.0, 1.0]:
		_banniere(Vector3(sg * 4.6, 5.2, -D * 0.5 + 0.06), 0.0, 2.2, 5.5)
		_poser("brasero", Vector3(sg * 3.6, 0, -D * 0.5 + 6.0), 0.0, 1.2); _flamme(Vector3(sg * 3.6, 1.3, -D * 0.5 + 6.0), 0.8, _rng.randf()); _lumiere(Vector3(sg * 3.6, 2.2, -D * 0.5 + 6.0), Color(1.0, 0.65, 0.35), 3.0, 11.0, true)
	for k in 3:
		for sg: float in [-1.0, 1.0]:
			var c := Vector3(sg * 5.4, 0, -9.3 + 9.4 * k)
			_poser("brasero", c, 0.0, 1.1); _occuper(p, c, Vector2(0.8, 0.8)); _flamme(c + Vector3(0, 1.2, 0), 0.6, _rng.randf()); _lumiere(c + Vector3(0, 2.0, 0), Color(1.0, 0.68, 0.4), 2.2, 7.5)
			_poser("banc", c + Vector3(0, 0, 2.4), -PI * 0.5 * sg); _poser("olivier", c + Vector3(0, 0, 4.6), 0.0, 1.3)
	_secret_mur(p, "O", "biblio")
	for m in ["E", "O"]:
		for k in 6: _au_mur(p, m, ["armure", "statue", "statue", "olivier"][k % 4], (k + 0.5) / 6.0, 1.3 if k % 4 != 3 else 1.1)
		for k in 3: _tableau(p, m, (k + 1.0) / 4.0 + 0.03, Vector2(1.5, 1.0)); _applique_mur(p, m, (k + 0.5) / 3.0)
	for z: float in [-8.0, 2.0, 11.0]: _lustre(p, Vector3(0, 0, z), "lustre_cristal", 2.0, 6.0)
	_quelquun(Vector3(2.6, 0, -D * 0.5 + 6.6), 0.0, "garde royal", ["Halte ! … Ah, un mage invité. Passe, mais garde les mains loin des rideaux.", "Le trésor ? Quel trésor ? Il n'y a AUCUN passage derrière les livres."])
	_batir(p)
