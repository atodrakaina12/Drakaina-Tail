extends Node3D
class_name Ponts
## Les ponts du royaume (assets/monde/ponts.json, tracés par tools/gen/routes.py) :
## ponts de pierre en dos d'âne, avec arches, piles dans l'eau et parapets ;
## ponts de bois avec planches, poutres, pieux et garde-corps. On marche dessus (collisions).

var mat_pierre: ShaderMaterial
var mat_bois: ShaderMaterial
var liste := []          # [{a, b, type, ...}] pour les tests et la carte

func setup() -> void:
	var d = JSON.parse_string(FileAccess.get_file_as_string("res://assets/monde/ponts.json"))
	if d == null: return
	var sh: Shader = load("res://shaders/pont.gdshader")
	mat_pierre = ShaderMaterial.new(); mat_pierre.shader = sh; mat_pierre.set_shader_parameter("bois", false)
	mat_bois = ShaderMaterial.new(); mat_bois.shader = sh; mat_bois.set_shader_parameter("bois", true)
	var br: Texture2D = load("res://assets/terrain/bruit.png")
	mat_pierre.set_shader_parameter("bruit", br); mat_bois.set_shader_parameter("bruit", br)
	for p in d.ponts:
		liste.append(p)
		if p.type == "bois": _pont_bois(p)
		else: _pont_pierre(p)

# ---------------------------------------------------------------- outils de maillage
var _v := PackedVector3Array()
var _n := PackedVector3Array()
var _uv := PackedVector2Array()

## quadrilatère a b c d (dans l'ordre du tour), normale tournée vers « dehors »
func _quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, dehors: Vector3, ua: Vector2, ub: Vector2, uc: Vector2, ud: Vector2) -> void:
	var n := (b - a).cross(d - a)
	if n.length_squared() < 1e-10: n = (c - b).cross(a - b)
	n = n.normalized()
	# face avant de Godot : sommets dans le sens des aiguilles d'une montre vus de dehors
	var tris := [[a, ua], [b, ub], [c, uc], [a, ua], [c, uc], [d, ud]]
	if n.dot(dehors) > 0.0:
		tris = [[a, ua], [c, uc], [b, ub], [a, ua], [d, ud], [c, uc]]
	else:
		n = -n
	for t in tris:
		_v.append(t[0]); _n.append(n); _uv.append(t[1])

## pavé (boîte) quelconque : centre, axes (demi-longueurs comprises)
func _boite(c: Vector3, ax: Vector3, ay: Vector3, az: Vector3) -> void:
	var p := [c - ax - ay - az, c + ax - ay - az, c + ax + ay - az, c - ax + ay - az,
		c - ax - ay + az, c + ax - ay + az, c + ax + ay + az, c - ax + ay + az]
	var lx := ax.length() * 2.0; var ly := ay.length() * 2.0; var lz := az.length() * 2.0
	_quad(p[0], p[1], p[2], p[3], -az, Vector2(0, 0), Vector2(lx, 0), Vector2(lx, ly), Vector2(0, ly))
	_quad(p[4], p[5], p[6], p[7], az, Vector2(0, 0), Vector2(lx, 0), Vector2(lx, ly), Vector2(0, ly))
	_quad(p[0], p[1], p[5], p[4], -ay, Vector2(0, 0), Vector2(lx, 0), Vector2(lx, lz), Vector2(0, lz))
	_quad(p[3], p[2], p[6], p[7], ay, Vector2(0, 0), Vector2(lx, 0), Vector2(lx, lz), Vector2(0, lz))
	_quad(p[0], p[3], p[7], p[4], -ax, Vector2(0, 0), Vector2(ly, 0), Vector2(ly, lz), Vector2(0, lz))
	_quad(p[1], p[2], p[6], p[5], ax, Vector2(0, 0), Vector2(ly, 0), Vector2(ly, lz), Vector2(0, lz))

func _finir(nom: String, mat: Material, centre: Vector3) -> void:
	var arr := []; arr.resize(Mesh.ARRAY_MAX)
	# sommets autour du centre du pont (précision des flottants)
	var loc := PackedVector3Array(); loc.resize(_v.size())
	for i in _v.size(): loc[i] = _v[i] - centre
	arr[Mesh.ARRAY_VERTEX] = loc; arr[Mesh.ARRAY_NORMAL] = _n; arr[Mesh.ARRAY_TEX_UV] = _uv
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	m.surface_set_material(0, mat)
	var mi := MeshInstance3D.new(); mi.name = nom; mi.mesh = m
	mi.position = centre
	mi.visibility_range_end = 2600.0
	add_child(mi)
	var body := StaticBody3D.new(); body.name = nom + "_corps"
	body.set_meta("sol", "bois" if nom.begins_with("PontBois") else "pierre")
	body.position = centre
	var cs := CollisionShape3D.new()
	var sh := ConcavePolygonShape3D.new()
	sh.backface_collision = true
	sh.set_faces(loc)
	cs.shape = sh
	body.add_child(cs)
	add_child(body)
	_v = PackedVector3Array(); _n = PackedVector3Array(); _uv = PackedVector2Array()

static func _v3(a: Array) -> Vector3:
	return Vector3(float(a[0]), float(a[1]), float(a[2]))

## dessus du tablier à la distance t du bout (t de 0 à L + 2 ext) : de A à B (avec la bosse),
## et sur les rallonges une rampe qui part du ras du sol ; jamais sous le sol
static func _dessus(A: Vector3, B: Vector3, u: Vector3, L: float, ext: Vector2, bosse: float, t: float) -> float:
	var x := t - ext.x
	var k := clampf(x / L, 0.0, 1.0)
	var top := lerpf(A.y, B.y, k) + bosse * sin(PI * k) + 0.04
	var g := WD.h0(A.x + u.x * x, A.z + u.z * x)
	if x < 0.0: top = lerpf(top, g - 0.08, smoothstep(0.0, 1.0, -x / ext.x))
	elif x > L: top = lerpf(top, g - 0.08, smoothstep(0.0, 1.0, (x - L) / ext.y))
	# toujours nettement au-dessus du sol, sauf au tout bout où le tablier sort du sol en pente douce
	var e := minf(t, L + ext.x + ext.y - t)
	return maxf(top, g + clampf(e / 1.5, 0.0, 1.0) * 0.2 - 0.08)

## longueur des rampes d'accès aux deux bouts : au moins 3 m, pente douce si le tablier est haut
static func _rampes(A: Vector3, B: Vector3, u: Vector3) -> Vector2:
	var ga := WD.h0(A.x - u.x * 3.0, A.z - u.z * 3.0)
	var gb := WD.h0(B.x + u.x * 3.0, B.z + u.z * 3.0)
	return Vector2(clampf((A.y - ga) / 0.2, 3.0, 16.0), clampf((B.y - gb) / 0.2, 3.0, 16.0))

# ---------------------------------------------------------------- pont de pierre
func _pont_pierre(p: Dictionary) -> void:
	var A := _v3(p.a); var B := _v3(p.b)
	# les bouts du tablier jamais sous le sol du jeu (même relief bicubique que la physique)
	A.y = maxf(A.y, WD.h0(A.x, A.z) + 0.05); B.y = maxf(B.y, WD.h0(B.x, B.z) + 0.05)
	var hz := Vector3(B.x - A.x, 0.0, B.z - A.z)
	var L := hz.length()
	if L < 2.0: return
	var u := hz / L
	var sd := Vector3(-u.z, 0.0, u.x)
	var W := float(p.largeur) + 0.8          # parapets compris
	var eau := float(p.eau)
	var ext := _rampes(A, B, u)              # le tablier mord sur la route de chaque côté
	var Lt := L + ext.x + ext.y
	var bosse := minf(0.07 * L, 1.8)
	var n_arch := maxi(1, int(round(L / 12.0)))
	var pile := 1.7
	var portee := (L - float(n_arch - 1) * pile) / float(n_arch)
	var ep := 0.75                           # épaisseur du tablier au sommet des arches
	var par := 0.85; var ep_par := 0.38
	# hauteur du dessus du tablier et du dessous de l'ouvrage le long du pont
	var pas := 0.4
	var ns := int(ceil(Lt / pas)) + 1
	var tops := PackedFloat32Array(); var bots := PackedFloat32Array(); var ts := PackedFloat32Array()
	for i in ns:
		var t := minf(float(i) * pas, Lt)
		var top := _dessus(A, B, u, L, ext, bosse, t)
		# sous l'ouvrage : arche, ou pile / culée posée sur le sol
		var x := t - ext.x
		var bot := 0.0
		var dans_arche := false
		if x > 0.0 and x < L:
			var j := floori(x / (portee + pile))
			var dx := x - float(j) * (portee + pile)
			if dx < portee:
				dans_arche = true
				var c := portee * 0.5
				var e := clampf((dx - c) / c, -1.0, 1.0)
				var nais := eau - 0.4
				var haut := top - ep
				bot = nais + (haut - nais) * sqrt(maxf(1.0 - e * e, 0.0))
		if not dans_arche:
			var g := WD.h0(A.x + u.x * x, A.z + u.z * x)
			bot = minf(g, eau) - 1.0
		tops.append(top); bots.append(bot); ts.append(t)
	var O := Vector3(A.x, 0.0, A.z) - u * ext.x
	for i in ns - 1:
		var t0 := ts[i]; var t1 := ts[i + 1]
		var p0 := O + u * t0; var p1 := O + u * t1
		var y0 := tops[i]; var y1 := tops[i + 1]
		var b0 := bots[i]; var b1 := bots[i + 1]
		for side: float in [-1.0, 1.0]:
			var so := sd * (W * 0.5) * side
			var si := sd * (W * 0.5 - ep_par) * side
			var out := sd * side
			# face extérieure : du dessous de l'ouvrage au haut du parapet
			_quad(p0 + so + Vector3(0, b0, 0), p1 + so + Vector3(0, b1, 0), p1 + so + Vector3(0, y1 + par, 0), p0 + so + Vector3(0, y0 + par, 0),
				out, Vector2(t0, b0), Vector2(t1, b1), Vector2(t1, y1 + par), Vector2(t0, y0 + par))
			# face intérieure du parapet
			_quad(p0 + si + Vector3(0, y0, 0), p1 + si + Vector3(0, y1, 0), p1 + si + Vector3(0, y1 + par, 0), p0 + si + Vector3(0, y0 + par, 0),
				-out, Vector2(t0, y0), Vector2(t1, y1), Vector2(t1, y1 + par), Vector2(t0, y0 + par))
			# chaperon (dessus du parapet)
			_quad(p0 + si + Vector3(0, y0 + par, 0), p1 + si + Vector3(0, y1 + par, 0), p1 + so + Vector3(0, y1 + par, 0), p0 + so + Vector3(0, y0 + par, 0),
				Vector3.UP, Vector2(t0, 0.0), Vector2(t1, 0.0), Vector2(t1, ep_par), Vector2(t0, ep_par))
		# chaussée (dalles) entre les parapets
		var li := sd * (W * 0.5 - ep_par)
		_quad(p0 - li + Vector3(0, y0, 0), p1 - li + Vector3(0, y1, 0), p1 + li + Vector3(0, y1, 0), p0 + li + Vector3(0, y0, 0),
			Vector3.UP, Vector2(t0, 0.0), Vector2(t1, 0.0), Vector2(t1, W - 2.0 * ep_par), Vector2(t0, W - 2.0 * ep_par))
		# dessous (intrados des arches)
		var lo := sd * (W * 0.5)
		_quad(p0 - lo + Vector3(0, b0, 0), p1 - lo + Vector3(0, b1, 0), p1 + lo + Vector3(0, b1, 0), p0 + lo + Vector3(0, b0, 0),
			Vector3.DOWN, Vector2(t0, 0.0), Vector2(t1, 0.0), Vector2(t1, W), Vector2(t0, W))
	# bouts : la tranche du tablier (dans le sol) et le bout des parapets
	for e in [[0, -1.0], [ns - 1, 1.0]]:
		var i: int = e[0]
		var pc := O + u * ts[i]
		var lo := sd * (W * 0.5)
		var dh := u * float(e[1])
		_quad(pc - lo + Vector3(0, bots[i], 0), pc + lo + Vector3(0, bots[i], 0), pc + lo + Vector3(0, tops[i], 0), pc - lo + Vector3(0, tops[i], 0),
			dh, Vector2(0, bots[i]), Vector2(W, bots[i]), Vector2(W, tops[i]), Vector2(0, tops[i]))
		for side: float in [-1.0, 1.0]:
			var so := sd * (W * 0.5) * side
			var si := sd * (W * 0.5 - ep_par) * side
			_quad(pc + si + Vector3(0, tops[i], 0), pc + so + Vector3(0, tops[i], 0), pc + so + Vector3(0, tops[i] + par, 0), pc + si + Vector3(0, tops[i] + par, 0),
				dh, Vector2(0, tops[i]), Vector2(ep_par, tops[i]), Vector2(ep_par, tops[i] + par), Vector2(0, tops[i] + par))
	_finir("PontPierre", mat_pierre, (A + B) * 0.5)

# ---------------------------------------------------------------- pont de bois
func _pont_bois(p: Dictionary) -> void:
	var A := _v3(p.a); var B := _v3(p.b)
	A.y = maxf(A.y, WD.h0(A.x, A.z) + 0.05); B.y = maxf(B.y, WD.h0(B.x, B.z) + 0.05)
	var hz := Vector3(B.x - A.x, 0.0, B.z - A.z)
	var L := hz.length()
	if L < 1.5: return
	var u := hz / L
	var sd := Vector3(-u.z, 0.0, u.x)
	var W := float(p.largeur) + 0.3
	var eau := float(p.eau)
	var ext := _rampes(A, B, u)
	var Lt := L + ext.x + ext.y
	var O := Vector3(A.x, 0.0, A.z) - u * ext.x
	var dy := B.y - A.y
	var pente := Vector3(u.x * Lt, dy * Lt / L, u.z * Lt).normalized()
	var mid := (A + B) * 0.5
	var up := pente.cross(sd).normalized()
	if up.y < 0.0: up = -up
	# tablier : planches en travers (le motif est dans le shader), en bande qui suit le profil
	var pas := 0.5
	var ns := int(ceil(Lt / pas)) + 1
	var ep := 0.18
	for i in ns - 1:
		var t0 := minf(float(i) * pas, Lt); var t1 := minf(float(i + 1) * pas, Lt)
		var y0 := _dessus(A, B, u, L, ext, 0.0, t0); var y1 := _dessus(A, B, u, L, ext, 0.0, t1)
		var p0 := O + u * t0; var p1 := O + u * t1
		# dessous du tablier : bien enfoncé dans le sol près des bouts (le joueur est toujours poussé vers le haut)
		var b0 := minf(y0 - ep, WD.h0(p0.x, p0.z) - 0.6); var b1 := minf(y1 - ep, WD.h0(p1.x, p1.z) - 0.6)
		var lw := sd * (W * 0.5)
		_quad(p0 - lw + Vector3(0, y0, 0), p1 - lw + Vector3(0, y1, 0), p1 + lw + Vector3(0, y1, 0), p0 + lw + Vector3(0, y0, 0),
			Vector3.UP, Vector2(t0, 0.0), Vector2(t1, 0.0), Vector2(t1, W), Vector2(t0, W))
		_quad(p0 - lw + Vector3(0, b0, 0), p1 - lw + Vector3(0, b1, 0), p1 + lw + Vector3(0, b1, 0), p0 + lw + Vector3(0, b0, 0),
			Vector3.DOWN, Vector2(t0, 0.0), Vector2(t1, 0.0), Vector2(t1, W), Vector2(t0, W))
		for side: float in [-1.0, 1.0]:
			_quad(p0 + lw * side + Vector3(0, b0, 0), p1 + lw * side + Vector3(0, b1, 0), p1 + lw * side + Vector3(0, y1, 0), p0 + lw * side + Vector3(0, y0, 0),
				sd * side, Vector2(t0, 0.0), Vector2(t1, 0.0), Vector2(t1, y1 - b1), Vector2(t0, y0 - b0))
	# deux longerons sous la partie au-dessus de l'eau
	for side: float in [-1.0, 1.0]:
		_boite(mid - up * 0.38 + sd * (W * 0.32 * side), pente * (L * 0.5 + 0.3), up * 0.2, sd * 0.14)
	# pieux, garde-corps
	var n_p := maxi(2, int(ceil(L / 3.5)) + 1)
	for k in n_p:
		var t := ext.x + L * float(k) / float(n_p - 1)
		var y := lerpf(A.y, B.y, clampf((t - ext.x) / L, 0.0, 1.0))
		for side: float in [-1.0, 1.0]:
			var c := O + u * t + sd * ((W * 0.5 - 0.08) * side)
			var g := minf(WD.h0(c.x, c.z), eau) - 0.6
			var top := y + 1.05
			_boite(Vector3(c.x, (top + g) * 0.5, c.z), u * 0.09, Vector3(0, (top - g) * 0.5, 0), sd * 0.09)
	for side: float in [-1.0, 1.0]:
		for hh: float in [1.0, 0.55]:
			var c := mid + up * hh + sd * ((W * 0.5 - 0.08) * side)
			_boite(c, pente * (L * 0.5 + 0.1), up * 0.055, sd * 0.06)
	_finir("PontBois", mat_bois, (A + B) * 0.5)
