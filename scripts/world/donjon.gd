extends Villes
class_name Donjon
## L'intérieur d'un donjon, bâti à la demande loin sous le monde : des salles et des couloirs tirés
## d'une graine, selon un thème (grotte, cristal, crypte, temple de la Lune, Nirvanis, tour, Corbeau,
## Cube de Tartare, manoir). Torches, braseros, lampes et cristaux l'éclairent. On en ressort par le
## cercle de lumière de la première salle (signal « sortie »).

const OS_ := 9
const ROCHE := 10
const METAL := 11
const CRISTAL := 12
const H_COULOIR := 4.4
const L_COULOIR := 2.1             # demi-largeur des couloirs

signal sortie

const THEMES := {
	"grotte":   {"mur": 10, "coul": 0, "sol": 10, "plafond": 10, "h": [7.0, 12.0], "lum": Color(1.0, 0.62, 0.32), "amb": Color(0.130, 0.117, 0.104), "torches": true, "cristaux": 0.2, "brut": true},
	"cristal":  {"mur": 10, "coul": 1, "sol": 10, "plafond": 10, "h": [8.0, 14.0], "lum": Color(0.35, 0.75, 1.0), "amb": Color(0.078, 0.130, 0.221), "torches": false, "cristaux": 1.0, "brut": true},
	"crypte":   {"mur": 2, "sol": 2, "plafond": 2, "h": [5.0, 6.5], "lum": Color(1.0, 0.6, 0.3), "amb": Color(0.104, 0.096, 0.088), "torches": true, "piliers": true},
	"lune":     {"mur": 2, "sol": 2, "plafond": 2, "h": [7.0, 10.0], "lum": Color(0.6, 0.72, 1.0), "amb": Color(0.104, 0.130, 0.234), "torches": true, "cristaux": 0.35, "piliers": true},
	"nirvanis": {"mur": 5, "bits": 2, "sol": 2, "plafond": 2, "h": [8.0, 12.0], "lum": Color(1.0, 0.76, 0.42), "amb": Color(0.156, 0.130, 0.104), "torches": true, "piliers": true},
	"tour":     {"mur": 2, "sol": 2, "plafond": 2, "h": [6.5, 8.0], "lum": Color(1.0, 0.66, 0.36), "amb": Color(0.117, 0.109, 0.104), "torches": true, "monte": true},
	"corbeau":  {"mur": 2, "sombre": true, "sol": 2, "plafond": 2, "h": [6.0, 7.5], "lum": Color(1.0, 0.35, 0.35), "amb": Color(0.091, 0.073, 0.104), "torches": true, "monte": true},
	"cube":     {"mur": 11, "sol": 11, "plafond": 11, "h": [6.0, 9.0], "lum": Color(1.0, 0.22, 0.16), "amb": Color(0.078, 0.047, 0.047), "torches": false, "lampes": true},
	"manoir":   {"mur": 2, "sol": 4, "plafond": 4, "h": [4.6, 5.6], "lum": Color(1.0, 0.62, 0.32), "amb": Color(0.104, 0.091, 0.078), "torches": true, "meubles": true},
}

var def := {}
var th := {}
var salles := []                   # {c: Vector2, a, b, y, h, portes: {dir: true}}
var couloirs := []                 # {de, vers, dir: Vector2, p0: Vector2, p1: Vector2, y0, y1}
var origine := Vector3.ZERO
var depart := Vector3.ZERO
var regard := Vector3.FORWARD
var ambiance := Color(0.04, 0.04, 0.045)
var coffres := []
var gardien := Vector3.ZERO
var _fl := PackedVector3Array()
var _fl_uv := PackedVector2Array()
var _fl_uv2 := PackedVector2Array()
var _rng := RandomNumberGenerator.new()
var nb_lumieres := 0

func construire(d: Dictionary, o: Vector3) -> void:
	def = d; origine = o
	th = THEMES.get(String(d.get("theme", "crypte")), THEMES.crypte)
	ambiance = th.amb
	_magnelia = false; _neige = 0
	mat = ShaderMaterial.new(); mat.shader = load("res://shaders/batiment.gdshader")
	mat.set_shader_parameter("bruit", load("res://assets/terrain/bruit.png"))
	Villes.facades(mat)
	_rng.seed = hash(String(d.id))
	_plan(int(d.get("salles", 8)))
	for k in salles.size(): _salle(k)
	for c in couloirs: _couloir(c)
	_sortie_cercle()
	for k in lots: _finir_lot(k)
	_finir_flammes()

# ---------------------------------------------------------------- plan : salles reliées par des couloirs droits
func _plan(n: int) -> void:
	var monte: bool = th.get("monte", false)
	var hr: Array = th.h
	salles = [{"c": Vector2.ZERO, "a": 8.0, "b": 8.0, "y": 0.0, "h": float(hr[0]), "portes": {}}]
	couloirs = []
	var essais := 0
	var dirs := [Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1)]
	while salles.size() < n and essais < 900:
		essais += 1
		var i := salles.size() - 1 if _rng.randf() < 0.6 else _rng.randi_range(0, salles.size() - 1)
		var s0: Dictionary = salles[i]
		var dir: Vector2 = dirs[_rng.randi_range(0, 3)]
		if (s0.portes as Dictionary).has(dir): continue
		var der := salles.size() == n - 1
		var a := 15.0 if der else _rng.randf_range(6.0, 12.5)
		var b := 15.0 if der else _rng.randf_range(6.0, 12.5)
		var L := _rng.randf_range(14.0, 22.0) if monte else _rng.randf_range(7.0, 20.0)
		var e0: float = s0.a if dir.x != 0.0 else s0.b
		var e1: float = a if dir.x != 0.0 else b
		var c: Vector2 = (s0.c as Vector2) + dir * (e0 + L + e1)
		var p0: Vector2 = (s0.c as Vector2) + dir * e0
		var p1: Vector2 = c - dir * e1
		if _occupe(c, a + 4.0, b + 4.0, -1, -1): continue
		var mn := Vector2(minf(p0.x, p1.x), minf(p0.y, p1.y)) - Vector2(3.0, 3.0)
		var mx := Vector2(maxf(p0.x, p1.x), maxf(p0.y, p1.y)) + Vector2(3.0, 3.0)
		if _occupe((mn + mx) * 0.5, (mx.x - mn.x) * 0.5, (mx.y - mn.y) * 0.5, i, -1): continue
		var y: float = float(s0.y) + (5.5 if monte else (_rng.randf_range(-1.2, 1.2) if th.get("brut", false) else 0.0))
		var h := _rng.randf_range(float(hr[0]), float(hr[1])) * (1.35 if der else 1.0)
		salles.append({"c": c, "a": a, "b": b, "y": y, "h": h, "portes": {}})
		(s0.portes as Dictionary)[dir] = true
		(salles[salles.size() - 1].portes as Dictionary)[-dir] = true
		couloirs.append({"de": i, "vers": salles.size() - 1, "dir": dir, "p0": p0, "p1": p1, "y0": float(s0.y), "y1": y})
	# la première salle : on arrive au milieu, on regarde vers le premier couloir
	var s: Dictionary = salles[0]
	depart = origine + Vector3(0.0, float(s.y) + 0.2, 0.0)
	if not couloirs.is_empty():
		var d0: Vector2 = couloirs[0].dir
		regard = Vector3(d0.x, 0.0, d0.y)
	var sb: Dictionary = salles[salles.size() - 1]
	gardien = origine + Vector3((sb.c as Vector2).x, float(sb.y), (sb.c as Vector2).y)

## une salle (ou un couloir, rectangle centré en c, demi-tailles a, b) chevauche-t-elle les autres ?
func _occupe(c: Vector2, a: float, b: float, sauf_salle: int, sauf2: int) -> bool:
	for k in salles.size():
		if k == sauf_salle or k == sauf2: continue
		var s: Dictionary = salles[k]
		if absf(c.x - (s.c as Vector2).x) < a + float(s.a) and absf(c.y - (s.c as Vector2).y) < b + float(s.b): return true
	for cc in couloirs:
		var p0: Vector2 = cc.p0; var p1: Vector2 = cc.p1
		var m := (p0 + p1) * 0.5
		var ha := absf(p1.x - p0.x) * 0.5 + 2.5; var hb := absf(p1.y - p0.y) * 0.5 + 2.5
		if absf(c.x - m.x) < a + ha - 4.0 and absf(c.y - m.y) < b + hb - 4.0: return true
	return false

# ---------------------------------------------------------------- matériaux du thème
func _st_mur(l: float) -> void:
	var g: int = th.mur
	if g == PIERRE: _style(PIERRE, 1 if th.get("sombre", false) else 0, 0, 0, l, _rng.randf())
	else: _style(g, int(th.get("bits", 0)), int(th.get("coul", 0)), 0, l, _rng.randf())

func _st_sol() -> void:
	var g: int = th.sol
	_style(g, 1 if (g == PIERRE and th.get("sombre", false)) else 0, int(th.get("coul", 0)) if g == ROCHE else 0, 0, 1.0, _rng.randf())

func _st_plafond() -> void:
	var g: int = th.plafond
	_style(g, 1 if (g == PIERRE and th.get("sombre", false)) else 0, int(th.get("coul", 0)) if g == ROCHE else 0, 0, 1.0, _rng.randf())

# ---------------------------------------------------------------- une salle
func _salle(k: int) -> void:
	var s: Dictionary = salles[k]
	var c := origine + Vector3((s.c as Vector2).x, float(s.y), (s.c as Vector2).y)
	var a: float = s.a; var b: float = s.b; var h: float = s.h
	var y := c.y
	_choisir(c.x, c.z)
	var brut: bool = th.get("brut", false)
	# sol et plafond
	_st_sol()
	_quad(Vector3(c.x - a - 1.0, y, c.z - b - 1.0), Vector3(c.x + a + 1.0, y, c.z - b - 1.0), Vector3(c.x + a + 1.0, y, c.z + b + 1.0), Vector3(c.x - a - 1.0, y, c.z + b + 1.0),
		Vector3.UP, Vector2(c.x - a, c.z - b), Vector2(c.x + a, c.z - b), Vector2(c.x + a, c.z + b), Vector2(c.x - a, c.z + b))
	_collision_boite(c, Vector3(a, 0, 0), Vector3(0, 0, b), y - 1.0, y)
	_st_plafond()
	_quad(Vector3(c.x - a - 1.0, y + h, c.z - b - 1.0), Vector3(c.x + a + 1.0, y + h, c.z - b - 1.0), Vector3(c.x + a + 1.0, y + h, c.z + b + 1.0), Vector3(c.x - a - 1.0, y + h, c.z + b + 1.0),
		Vector3.DOWN, Vector2(c.x - a, c.z - b), Vector2(c.x + a, c.z - b), Vector2(c.x + a, c.z + b), Vector2(c.x - a, c.z + b))
	_collision_boite(c, Vector3(a + 1.0, 0, 0), Vector3(0, 0, b + 1.0), y + h, y + h + 1.0)
	# quatre murs, percés là où partent les couloirs
	for dir in [Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1)]:
		var e: float = a if dir.x != 0.0 else b
		var w: float = b if dir.x != 0.0 else a
		var nd := Vector3(dir.x, 0.0, dir.y)
		var tg := Vector3(-dir.y, 0.0, dir.x)
		var porte: bool = (s.portes as Dictionary).has(dir)
		var morceaux := [[-w - 1.0, -L_COULOIR, 0.0], [L_COULOIR, w + 1.0, 0.0]] if porte else [[-w - 1.0, w + 1.0, 0.0]]
		for m in morceaux:
			var u0: float = m[0]; var u1: float = m[1]
			if brut:
				var nseg := maxi(1, int((u1 - u0) / 2.6))
				var pas := (u1 - u0) / float(nseg)
				for j in nseg:
					var r := _rng.randf_range(0.0, 1.4)
					var uc := u0 + pas * (float(j) + 0.5)
					var pc := c + nd * (e + 0.6 - r) + tg * uc
					_st_mur(pas)
					_boite(pc, tg * (pas * 0.5 + 0.05), nd * 0.6, y - 0.5, y + h + 0.5, y)
					_collision_boite(pc, tg * (pas * 0.5), nd * 0.6, y - 0.5, y + h + 0.5)
			else:
				var uc := (u0 + u1) * 0.5
				var pc := c + nd * (e + 0.5) + tg * uc
				_st_mur(u1 - u0)
				_mur(pc - tg * ((u1 - u0) * 0.5) - nd * 0.5, pc + tg * ((u1 - u0) * 0.5) - nd * 0.5, y, y + h, y, -nd)
				_collision_boite(pc, tg * ((u1 - u0) * 0.5), nd * 0.5, y - 0.5, y + h + 0.5)
		if porte:
			# linteau au-dessus du passage
			var pc := c + nd * (e + 0.5)
			_st_mur(L_COULOIR * 2.0)
			_mur(pc - tg * L_COULOIR - nd * 0.5, pc + tg * L_COULOIR - nd * 0.5, y + H_COULOIR, y + h, y, -nd)
			_collision_boite(pc, tg * L_COULOIR, nd * 0.5, y + H_COULOIR, y + h + 0.5)
			# torches de part et d'autre du passage
			if th.get("torches", false):
				for sg: float in [-1.0, 1.0]:
					_torche(c + nd * (e - 0.05) + tg * (L_COULOIR + 1.1) * sg + Vector3(0, y + 2.6, 0), -nd)
	# lumière d'ensemble de la salle
	var lc := OmniLight3D.new(); lc.light_color = (th.lum as Color).lerp(Color(1, 1, 1), 0.25)
	lc.light_energy = 2.2 if k > 0 else 2.6; lc.omni_range = maxf(a, b) * 2.0 + 8.0; lc.omni_attenuation = 0.9
	lc.position = c + Vector3(0, h * 0.8, 0)
	add_child(lc); nb_lumieres += 1
	_decor(k, c, a, b, h)

# ---------------------------------------------------------------- un couloir (droit, en pente dans les tours)
func _couloir(cc: Dictionary) -> void:
	var dir: Vector2 = cc.dir
	var p0 := origine + Vector3((cc.p0 as Vector2).x, float(cc.y0), (cc.p0 as Vector2).y)
	var p1 := origine + Vector3((cc.p1 as Vector2).x, float(cc.y1), (cc.p1 as Vector2).y)
	var nd := Vector3(dir.x, 0.0, dir.y); var tg := Vector3(-dir.y, 0.0, dir.x)
	var L := Vector2(p1.x - p0.x, p1.z - p0.z).length()
	_choisir((p0.x + p1.x) * 0.5, (p0.z + p1.z) * 0.5)
	var q0 := p0 - nd * 0.4; var q1 := p1 + nd * 0.4
	# sol, plafond
	_st_sol()
	_quad(q0 - tg * L_COULOIR, q1 - tg * L_COULOIR, q1 + tg * L_COULOIR, q0 + tg * L_COULOIR, Vector3.UP,
		Vector2(0, 0), Vector2(L, 0), Vector2(L, L_COULOIR * 2.0), Vector2(0, L_COULOIR * 2.0))
	_st_plafond()
	var up := Vector3(0, H_COULOIR, 0)
	_quad(q0 - tg * L_COULOIR + up, q1 - tg * L_COULOIR + up, q1 + tg * L_COULOIR + up, q0 + tg * L_COULOIR + up, Vector3.DOWN,
		Vector2(0, 0), Vector2(L, 0), Vector2(L, L_COULOIR * 2.0), Vector2(0, L_COULOIR * 2.0))
	# murs
	for sg: float in [-1.0, 1.0]:
		var o := tg * (L_COULOIR * sg)
		_st_mur(L)
		_quad(q0 + o, q1 + o, q1 + o + up, q0 + o + up, -tg * sg, Vector2(0, 0), Vector2(L, 0), Vector2(L, H_COULOIR), Vector2(0, H_COULOIR))
		var mid := (q0 + q1) * 0.5 + tg * ((L_COULOIR + 0.5) * sg)
		_collision_boite(mid, nd * (L * 0.5 + 0.4), tg * 0.5, minf(p0.y, p1.y) - 0.6, maxf(p0.y, p1.y) + H_COULOIR + 0.6)
	# collisions du sol (une rampe si le couloir monte : elle rejoint juste le sol des salles) et du plafond
	_rampe(p0, p1, L_COULOIR * 2.0)
	_rampe(q0 + up + Vector3(0, 0.75, 0), q1 + up + Vector3(0, 0.75, 0), L_COULOIR * 2.0)
	if th.get("torches", false) and L > 9.0:
		_torche((p0 + p1) * 0.5 + tg * (L_COULOIR - 0.05) + Vector3(0, 2.4, 0), -tg)

## boîte de collision inclinée, de a à b (le dessus passe par a et b), largeur w, épaisseur 0,7
func _rampe(a: Vector3, b: Vector3, w: float) -> void:
	var d := b - a
	var L := d.length()
	if L < 0.01: return
	var z := d / L
	var x := Vector3(-z.z, 0.0, z.x).normalized()
	var y := z.cross(x).normalized()
	if y.y < 0.0: y = -y; x = -x
	var cs := CollisionShape3D.new(); var bx := BoxShape3D.new(); bx.size = Vector3(w, 0.7, L)
	cs.shape = bx
	cs.transform = Transform3D(Basis(x, y, z), (a + b) * 0.5 - y * 0.35)
	corps.add_child(cs)

# ---------------------------------------------------------------- torches, flammes
func _torche(p: Vector3, dehors: Vector3) -> void:
	var on := dehors.normalized()
	_style(BOIS, 0, 0, 0, 0.3, _rng.randf())
	_boite(p + on * 0.18, Vector3(0.07, 0, 0), Vector3(0, 0, 0.07), p.y - 0.55, p.y, p.y - 0.55)
	_flamme(p + on * 0.18, 0.55, _rng.randf())
	var l := OmniLight3D.new(); l.light_color = th.lum; l.light_energy = 2.6; l.omni_range = 13.0; l.omni_attenuation = 1.1
	l.position = p + on * 0.5 + Vector3(0, 0.3, 0)
	add_child(l); nb_lumieres += 1

func _flamme(p: Vector3, h: float, g: float) -> void:
	# pour les sons : le feu crépite (SonsMonde cherche les plus proches dans le groupe « feux »)
	var mk := Marker3D.new(); mk.position = p + Vector3(0, h * 0.4, 0); mk.add_to_group("feux"); add_child(mk)
	var w := h * 0.42
	for ax in [Vector3(w, 0, 0), Vector3(0, 0, w)]:
		var a: Vector3 = p - ax; var b: Vector3 = p + ax
		for q in [[a, Vector2(0, 0)], [b, Vector2(1, 0)], [b + Vector3(0, h, 0), Vector2(1, 1)], [a, Vector2(0, 0)], [b + Vector3(0, h, 0), Vector2(1, 1)], [a + Vector3(0, h, 0), Vector2(0, 1)]]:
			_fl.append(q[0]); _fl_uv.append(q[1]); _fl_uv2.append(Vector2(0.0, g))

func _finir_flammes() -> void:
	if _fl.is_empty(): return
	var arr := []; arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = _fl; arr[Mesh.ARRAY_TEX_UV] = _fl_uv; arr[Mesh.ARRAY_TEX_UV2] = _fl_uv2
	var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var fm := ShaderMaterial.new(); fm.shader = load("res://shaders/flamme.gdshader")
	m.surface_set_material(0, fm)
	var mi := MeshInstance3D.new(); mi.mesh = m; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)

func _cristal(p: Vector3, y: float, h: float, r: float, coul := 0) -> void:
	_style(CRISTAL, 0, coul, 0, 1.0, _rng.randf())
	var pts := []
	for k in 6:
		var a := TAU * float(k) / 6.0
		pts.append(p + Vector3(cos(a), 0, sin(a)) * r)
	var top := Vector3(p.x, y + h + r * 1.4, p.z)
	for k in 6:
		var a2: Vector3 = pts[k]; var b2: Vector3 = pts[(k + 1) % 6]
		_mur(a2, b2, y, y + h, y, (a2 + b2) * 0.5 - p)
		_tri(Vector3(a2.x, y + h, a2.z), Vector3(b2.x, y + h, b2.z), top, (a2 + b2) * 0.5 - p + Vector3(0, 0.5, 0), Vector2(0, 0), Vector2(r, 0), Vector2(r * 0.5, r * 1.4))

func _cone(p: Vector3, y: float, h: float, r: float, vers_bas := false) -> void:
	var pts := []
	for k in 6:
		var a := TAU * float(k) / 6.0 + _rng.randf() * 0.3
		pts.append(p + Vector3(cos(a), 0, sin(a)) * r * _rng.randf_range(0.8, 1.15))
	var pointe := Vector3(p.x, y + (-h if vers_bas else h), p.z)
	for k in 6:
		var a2: Vector3 = pts[k]; var b2: Vector3 = pts[(k + 1) % 6]
		_tri(Vector3(a2.x, y, a2.z), Vector3(b2.x, y, b2.z), pointe, (a2 + b2) * 0.5 - p + Vector3(0, -0.4 if vers_bas else 0.4, 0), Vector2(0, 0), Vector2(r, 0), Vector2(r * 0.5, h))

# ---------------------------------------------------------------- décor des salles
func _decor(k: int, c: Vector3, a: float, b: float, h: float) -> void:
	var y := c.y
	var der := k == salles.size() - 1
	var nbp: int = (salles[k].portes as Dictionary).size()
	# piliers des grandes salles
	if th.get("piliers", false) and a > 8.5 and b > 8.5:
		for sx: float in [-1.0, 1.0]:
			for j in 2:
				var p := c + Vector3(sx * a * 0.55, 0, (float(j) - 0.5) * b * 1.0)
				_st_mur(1.6)
				_boite(p, Vector3(0.8, 0, 0), Vector3(0, 0, 0.8), y, y + h, y, false)
				_collision_boite(p, Vector3(0.8, 0, 0), Vector3(0, 0, 0.8), y, y + h)
	# grottes : stalagmites et stalactites
	if th.get("brut", false):
		for j in int(a * b / 12.0):
			# au pied des murs surtout (les passages restent libres)
			var p := c + Vector3(_rng.randf_range(-a + 0.8, a - 0.8), 0, _rng.randf_range(-b + 0.8, b - 0.8))
			if absf(p.x - c.x) < 3.0 or absf(p.z - c.z) < 3.0: continue
			if absf(p.x - c.x) < a - 3.0 and absf(p.z - c.z) < b - 3.0 and _rng.randf() < 0.7: continue
			_style(ROCHE, 0, 2 if _rng.randf() < 0.5 else 0, 0, 1.0, _rng.randf())
			if _rng.randf() < 0.55:
				_cone(p, y - 0.1, _rng.randf_range(0.5, 2.2), _rng.randf_range(0.2, 0.55))
			else:
				_cone(p, y + h + 0.1, _rng.randf_range(0.8, 3.0), _rng.randf_range(0.2, 0.6), true)
		# gros blocs de roche contre les murs : la grotte n'est plus une boîte
		for j in int((a + b) / 3.0):
			var cote := _rng.randi_range(0, 3)
			var u := _rng.randf_range(-1.0, 1.0)
			var p := c + (Vector3((a - 0.6) * (1.0 if cote == 0 else -1.0), 0, u * b) if cote < 2 else Vector3(u * a, 0, (b - 0.6) * (1.0 if cote == 2 else -1.0)))
			if absf(u) < 0.35: continue
			var s := _rng.randf_range(1.2, 2.8)
			var an := _rng.randf() * TAU
			var tb := Vector3(cos(an), 0, sin(an))
			_style(ROCHE, 0, int(th.get("coul", 0)), 0, 1.0, _rng.randf())
			_boite(p, tb * s, Vector3(-tb.z, 0, tb.x) * s * _rng.randf_range(0.6, 1.0), y - 0.3, y + _rng.randf_range(1.0, h * 0.8), y)
	# cristaux
	var pc: float = th.get("cristaux", 0.0)
	if pc > 0.0:
		var nc := int(a * b / 14.0 * pc)
		for j in nc:
			var p := c + Vector3(_rng.randf_range(-a + 1.0, a - 1.0), 0, _rng.randf_range(-b + 1.0, b - 1.0))
			if absf(p.x - c.x) < a - 2.5 and absf(p.z - c.z) < b - 2.5 and _rng.randf() < 0.6: continue      # surtout au pied des murs
			_cristal(p, y - 0.2, _rng.randf_range(0.8, 3.5), _rng.randf_range(0.25, 0.7), 1 if _rng.randf() < 0.25 else 0)
		if nc > 0:
			for j in 2:
				var l := OmniLight3D.new(); l.light_color = Color(0.4, 0.8, 1.0); l.light_energy = 2.6; l.omni_range = 15.0
				l.position = c + Vector3(_rng.randf_range(-a, a) * 0.6, 1.5, _rng.randf_range(-b, b) * 0.6)
				add_child(l); nb_lumieres += 1
	# Cube : lampes rouges au plafond
	if th.get("lampes", false):
		for j in 2:
			var p := c + Vector3(_rng.randf_range(-a, a) * 0.5, 0, _rng.randf_range(-b, b) * 0.5)
			_style(CRISTAL, 0, 1, 0, 1.0, 0.3)
			_boite(p, Vector3(0.6, 0, 0), Vector3(0, 0, 0.6), y + h - 0.4, y + h, y + h - 0.4)
			var l := OmniLight3D.new(); l.light_color = th.lum; l.light_energy = 2.0; l.omni_range = 13.0
			l.position = p + Vector3(0, y + h - 1.0, 0)
			add_child(l); nb_lumieres += 1
	# manoir : caisses, tables
	if th.get("meubles", false):
		for j in 4:
			var p := c + Vector3(_rng.randf_range(-a + 1.5, a - 1.5), 0, _rng.randf_range(-b + 1.5, b - 1.5))
			if absf(p.x - c.x) < 3.4 or absf(p.z - c.z) < 3.4: continue      # les passages restent libres
			_style(BOIS, 0, 0, 0, 1.0, _rng.randf())
			var s := _rng.randf_range(0.4, 0.8)
			_boite(p, Vector3(s, 0, 0), Vector3(0, 0, s), y, y + s * 1.5, y)
			_collision_boite(p, Vector3(s, 0, 0), Vector3(0, 0, s), y, y + s * 1.5)
	# coffre au fond des salles en cul-de-sac
	if k > 0 and not der and nbp == 1:
		var p := c + Vector3((a - 2.0) * (1.0 if _rng.randf() < 0.5 else -1.0), 0, (b - 2.0) * (1.0 if _rng.randf() < 0.5 else -1.0))
		_style(BOIS, 0, 0, 0, 1.2, 0.5)
		_boite(p, Vector3(0.65, 0, 0), Vector3(0, 0, 0.42), y, y + 0.75, y)
		_style(METAL, 0, 0, 0, 1.3, 0.2)
		_boite(p, Vector3(0.67, 0, 0), Vector3(0, 0, 0.44), y + 0.5, y + 0.6, y + 0.5)
		_collision_boite(p, Vector3(0.65, 0, 0), Vector3(0, 0, 0.42), y, y + 0.75)
		coffres.append(Vector3(p.x, y, p.z))
	# la salle du gardien : une estrade et des braseros
	if der:
		_st_sol()
		_boite(c, Vector3(4.5, 0, 0), Vector3(0, 0, 4.5), y, y + 0.6, y)
		_collision_boite(c, Vector3(4.5, 0, 0), Vector3(0, 0, 4.5), y, y + 0.6)
		for j in 6:
			var an := TAU * float(j) / 6.0
			var p := c + Vector3(cos(an) * (a - 3.0), 0, sin(an) * (b - 3.0))
			_st_mur(0.8)
			_boite(p, Vector3(0.45, 0, 0), Vector3(0, 0, 0.45), y, y + 1.1, y)
			_flamme(p + Vector3(0, y + 1.1, 0), 0.9, _rng.randf())
			var l := OmniLight3D.new(); l.light_color = th.lum; l.light_energy = 1.8; l.omni_range = 11.0
			l.position = p + Vector3(0, y + 2.0, 0)
			add_child(l); nb_lumieres += 1

# ---------------------------------------------------------------- le cercle de sortie (première salle)
func _sortie_cercle() -> void:
	var s: Dictionary = salles[0]
	# du côté opposé au premier couloir
	var off := -Vector3(regard.x, 0, regard.z) * (float(s.a) - 2.8)
	var c := origine + Vector3(0, float(s.y), 0) + off
	_choisir(c.x, c.z)
	_style(CRISTAL, 0, 0, 0, 1.0, 0.5)
	for k in 24:
		var a0 := TAU * float(k) / 24.0; var a1 := TAU * float(k + 1) / 24.0
		var o0 := Vector3(cos(a0), 0, sin(a0)); var o1 := Vector3(cos(a1), 0, sin(a1))
		_quad(c + o0 * 1.5 + Vector3(0, 0.04, 0), c + o1 * 1.5 + Vector3(0, 0.04, 0), c + o1 * 1.9 + Vector3(0, 0.04, 0), c + o0 * 1.9 + Vector3(0, 0.04, 0),
			Vector3.UP, Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1))
	var l := OmniLight3D.new(); l.light_color = Color(0.5, 0.85, 1.0); l.light_energy = 1.6; l.omni_range = 7.0
	l.position = c + Vector3(0, 1.2, 0); add_child(l); nb_lumieres += 1
	var ar := Area3D.new(); ar.name = "Sortie"; ar.collision_mask = 0xFFFF
	var cs := CollisionShape3D.new(); var cy := CylinderShape3D.new(); cy.radius = 1.3; cy.height = 2.0
	cs.shape = cy; ar.add_child(cs)
	add_child(ar)
	ar.global_position = c + Vector3(0, 1.0, 0)
	ar.body_entered.connect(func(bd): if bd is CharacterBody3D: sortie.emit())
	# on arrive un peu plus loin, dos à la sortie
	depart = origine + Vector3(0, float(s.y) + 0.2, 0) + Vector3(regard.x, 0, regard.z) * 1.5
