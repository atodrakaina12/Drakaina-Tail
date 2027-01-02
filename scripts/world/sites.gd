extends Villes
class_name Sites
## Les lieux remarquables du royaume (assets/sites/sites.json, fait par tools/sites/sites.py) :
## ruines, manoir, tours, cimetière des dragons, cube de Tartare, sanctuaire, tombe, temple, grotte.
## Les murs, la pierre, les os, la roche, le métal du Cube et les cristaux sont dessinés par
## shaders/batiment.gdshader. Chaque donjon a son entrée : y entrer appelle main.entrer_donjon().

const OS_ := 9
const ROCHE := 10
const METAL := 11
const CRISTAL := 12

signal entree(def: Dictionary, dehors: Vector3, regard: Vector3)

var sites := []                  # sites.json
var entrees := []                # [{def, p, dehors}] (essais, captures)
var _flammes := PackedVector3Array()
var _flammes_uv := PackedVector2Array()
var _flammes_uv2 := PackedVector2Array()
var foret_ref: Node

func construire(foret: Node) -> void:
	var t0 := Time.get_ticks_msec()
	foret_ref = foret
	mat = ShaderMaterial.new(); mat.shader = load("res://shaders/batiment.gdshader")
	mat.set_shader_parameter("bruit", load("res://assets/terrain/bruit.png"))
	Villes.facades(mat)
	var f := "res://assets/sites/sites.json"
	if not FileAccess.file_exists(f): return
	var d = JSON.parse_string(FileAccess.get_file_as_string(f))
	if d == null: return
	sites = d.sites
	for s in sites:
		_neige = 2 if float(s.y) > 1000.0 else 0
		_magnelia = false
		match String(s.type):
			"ruine_guilde": _ruine_guilde(s)
			"refuge": _refuge(s)
			"manoir": _manoir(s)
			"ruines": _ruines(s)
			"nirvanis": _nirvanis(s)
			"dragons": _dragons(s)
			"tour_paradis": _tour_paradis(s)
			"tombe": _tombe(s)
			"tour_corbeau": _tour_corbeau(s)
			"cube": _cube(s)
			"sanctuaire": _sanctuaire(s)
			"temple_lune": _temple_lune(s)
			"grotte": _grotte(s)
	for k in lots: _finir_lot(k)
	_finir_flammes()
	print("sites : %d lieux, %d entrées de donjon, %d ms" % [sites.size(), entrees.size(), Time.get_ticks_msec() - t0])

# ---------------------------------------------------------------- outils
func _rng(s: Dictionary) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new(); r.seed = int(s.graine)
	return r

func _centre(s: Dictionary) -> Vector3:
	return Vector3(float(s.x), 0.0, float(s.z))

func _sol(p: Vector3) -> float:
	return WD.h0(p.x, p.z)

## pierre sombre (tour du Corbeau) : PIERRE avec le bit 1
func _pierre(sombre := false, l := 1.0, g := 0.3) -> void:
	_style(PIERRE, 1 if sombre else 0, 0, 0, l, g)

## poutre (ou os) de section carrée de a à b, largeur w
func _poutre(a: Vector3, b: Vector3, w: float) -> void:
	var d := b - a
	var L := d.length()
	if L < 0.01: return
	d /= L
	var up := Vector3.UP if absf(d.y) < 0.9 else Vector3.RIGHT
	var s1 := d.cross(up).normalized() * (w * 0.5)
	var s2 := d.cross(s1).normalized() * (w * 0.5)
	var c := [a - s1 - s2, a + s1 - s2, a + s1 + s2, a - s1 + s2]
	var e := [b - s1 - s2, b + s1 - s2, b + s1 + s2, b - s1 + s2]
	for i in 4:
		var j := (i + 1) % 4
		var mid: Vector3 = ((c[i] as Vector3) + (c[j] as Vector3)) * 0.5 - a
		_quad(c[i], c[j], e[j], e[i], mid, Vector2(0, 0), Vector2(w, 0), Vector2(w, L), Vector2(0, L))
	_quad(c[0], c[1], c[2], c[3], -d, Vector2(0, 0), Vector2(w, 0), Vector2(w, w), Vector2(0, w))
	_quad(e[0], e[1], e[2], e[3], d, Vector2(0, 0), Vector2(w, 0), Vector2(w, w), Vector2(0, w))

## colonne à 8 pans (centre au sol c), du bas y0 au haut y1, avec un chapiteau
func _colonne(c: Vector3, r: float, y0: float, y1: float, chapiteau := true, collision := true) -> void:
	var pts := []
	for k in 8:
		var a := TAU * (float(k) + 0.5) / 8.0
		pts.append(c + Vector3(cos(a), 0.0, sin(a)) * r)
	for k in 8:
		var a2: Vector3 = pts[k]; var b2: Vector3 = pts[(k + 1) % 8]
		_mur(a2, b2, y0, y1, y0, (a2 + b2) * 0.5 - c)
	for k in 8:
		var a2: Vector3 = pts[k]; var b2: Vector3 = pts[(k + 1) % 8]
		_tri(Vector3(a2.x, y1, a2.z), Vector3(b2.x, y1, b2.z), Vector3(c.x, y1, c.z), Vector3.UP, Vector2(0, 0), Vector2(r, 0), Vector2(r * 0.5, r))
	if chapiteau:
		_boite(c, Vector3(r * 1.35, 0, 0), Vector3(0, 0, r * 1.35), y1, y1 + 0.45, y1)
	if collision:
		var cs := CollisionShape3D.new(); var cy := CylinderShape3D.new(); cy.radius = r; cy.height = y1 - y0
		cs.shape = cy; cs.position = Vector3(c.x, (y0 + y1) * 0.5, c.z); corps.add_child(cs)

## mur en ruine : des pans de hauteurs inégales (quelques brèches), de p0 à p1
func _mur_ruine(p0: Vector3, p1: Vector3, base: float, bas: float, hmax: float, ep: float, rng: RandomNumberGenerator, sombre := false) -> void:
	var L := (p1 - p0).length()
	var t := (p1 - p0) / L
	var o := Vector3(-t.z, 0.0, t.x)
	var n := maxi(1, int(L / 2.4))
	var pas := L / float(n)
	for k in n:
		if rng.randf() < 0.14: continue
		var h := hmax * (0.25 + 0.75 * rng.randf()) if rng.randf() < 0.7 else hmax
		var cc := p0 + t * (pas * (float(k) + 0.5))
		_pierre(sombre, pas, rng.randf())
		_boite(cc, t * (pas * 0.5), o * (ep * 0.5), bas, base + h, base)
		_collision_boite(cc, t * (pas * 0.5), o * (ep * 0.5), bas, base + h)

## éboulis : des blocs de pierre tombés
func _eboulis(c: Vector3, R: float, n: int, rng: RandomNumberGenerator, sombre := false) -> void:
	for k in n:
		var a := rng.randf() * TAU; var r := R * sqrt(rng.randf())
		var p := c + Vector3(cos(a), 0.0, sin(a)) * r
		var s := rng.randf_range(0.35, 1.1)
		var b := rng.randf() * TAU
		var t := Vector3(cos(b), 0.0, sin(b))
		var g := _sol(p)
		_pierre(sombre, s, rng.randf())
		_boite(p, t * s, Vector3(-t.z, 0.0, t.x) * (s * rng.randf_range(0.6, 1.0)), g - 0.4, g + s * rng.randf_range(0.6, 1.2), g)

## flamme (deux quads croisés) pour les torches et les braseros
func _flamme(p: Vector3, h: float, g: float) -> void:
	# pour les sons : le feu crépite (SonsMonde cherche les plus proches dans le groupe « feux »)
	var mk := Marker3D.new(); mk.position = p + Vector3(0, h * 0.4, 0); mk.add_to_group("feux"); add_child(mk)
	var w := h * 0.42
	for ax in [Vector3(w, 0, 0), Vector3(0, 0, w)]:
		var a: Vector3 = p - ax; var b: Vector3 = p + ax
		for q in [[a, Vector2(0, 0)], [b, Vector2(1, 0)], [b + Vector3(0, h, 0), Vector2(1, 1)], [a, Vector2(0, 0)], [b + Vector3(0, h, 0), Vector2(1, 1)], [a + Vector3(0, h, 0), Vector2(0, 1)]]:
			_flammes.append(q[0]); _flammes_uv.append(q[1]); _flammes_uv2.append(Vector2(0.0, g))

func _finir_flammes() -> void:
	if _flammes.is_empty(): return
	var arr := []; arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = _flammes; arr[Mesh.ARRAY_TEX_UV] = _flammes_uv; arr[Mesh.ARRAY_TEX_UV2] = _flammes_uv2
	var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var fm := ShaderMaterial.new(); fm.shader = load("res://shaders/flamme.gdshader")
	m.surface_set_material(0, fm)
	var mi := MeshInstance3D.new(); mi.mesh = m; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = 1500.0
	add_child(mi)

## brasero de pierre avec son feu et sa lumière
func _brasero(p: Vector3, g: float) -> void:
	_pierre(false, 0.8, g)
	_boite(p, Vector3(0.45, 0, 0), Vector3(0, 0, 0.45), _sol(p) - 0.3, _sol(p) + 1.0, _sol(p))
	_flamme(p + Vector3(0, _sol(p) + 1.0, 0), 0.9, g)
	var l := OmniLight3D.new(); l.light_color = Color(1.0, 0.62, 0.3); l.light_energy = 1.6; l.omni_range = 11.0
	l.position = p + Vector3(0, _sol(p) + 1.8, 0); l.distance_fade_enabled = true; l.distance_fade_begin = 120.0; l.distance_fade_length = 40.0
	add_child(l)

## entrée d'un donjon : une aire devant la porte ; on ressort à 'dehors' en regardant 'regard'
func _entree(def: Dictionary, p: Vector3, dehors: Vector3, larg := 3.0) -> void:
	var on := dehors.normalized()
	var a := Area3D.new(); a.name = "Entree_" + String(def.id)
	var cs := CollisionShape3D.new(); var bx := BoxShape3D.new(); bx.size = Vector3(larg, 8.0, 2.4)
	cs.shape = bx; a.add_child(cs)
	a.monitoring = true
	a.collision_mask = 0xFFFF
	add_child(a)
	var gy := minf(WD.h0(p.x, p.z), WD.h0(p.x + on.x, p.z + on.z))
	a.global_transform = Transform3D(Basis.looking_at(-on, Vector3.UP), Vector3(p.x, gy + 3.0, p.z) + on * 0.5)
	var sortie := p + on * 4.5
	sortie.y = WD.h0(sortie.x, sortie.z)
	p.y = gy
	a.body_entered.connect(func(b): if b is CharacterBody3D: entree.emit(def, sortie, on))
	entrees.append({"def": def, "p": p, "dehors": on, "sortie": sortie})

## porte sombre (une ouverture noire) dans un mur, centrée en p, regardant 'dehors'
func _porte_noire(p: Vector3, dehors: Vector3, le_long: Vector3, w: float, h: float, y: float) -> void:
	var t := le_long.normalized() * (w * 0.5)
	var o := dehors.normalized() * 0.06
	_style(ROCHE, 0, 3, 0, w, 0.1)
	_quad(Vector3((p - t + o).x, y, (p - t + o).z), Vector3((p + t + o).x, y, (p + t + o).z), Vector3((p + t + o).x, y + h, (p + t + o).z), Vector3((p - t + o).x, y + h, (p - t + o).z),
		dehors, Vector2(0, 0), Vector2(w, 0), Vector2(w, h), Vector2(0, h))

# ---------------------------------------------------------------- ancienne guilde d'Oaklen (ruines, caveau)
func _ruine_guilde(s: Dictionary) -> void:
	var rng := _rng(s)
	var ax: Array = _axes(s); var t: Vector3 = ax[0]; var n: Vector3 = ax[1]
	var c := _centre(s)
	_choisir(c.x, c.z)
	var hx := t * 15.0; var hz := n * 9.0
	var g := _sol_rect(c, hx, hz)
	var base := g.x + 0.1; var bas := g.y - 1.2
	var coins := [c - hx - hz, c + hx - hz, c + hx + hz, c - hx + hz]
	for i in 4:
		_mur_ruine(coins[i], coins[(i + 1) % 4], base, bas, 7.5, 0.9, rng)
	# la tour effondrée, au coin
	var tc := c + hx + hz - t * 3.5 - n * 3.5
	for i in 4:
		var q := [tc - t * 4.0 - n * 4.0, tc + t * 4.0 - n * 4.0, tc + t * 4.0 + n * 4.0, tc - t * 4.0 + n * 4.0]
		_mur_ruine(q[i], q[(i + 1) % 4], base, bas, 15.0, 1.1, rng)
	# dallage brisé dans la grande salle
	_pierre(false, 1.0, 0.2)
	for k in 18:
		var p := c + t * rng.randf_range(-13.0, 13.0) + n * rng.randf_range(-7.0, 7.0)
		var w := rng.randf_range(0.8, 2.2)
		_boite(p, t * w, n * (w * rng.randf_range(0.5, 1.0)), _sol(p) - 0.2, _sol(p) + 0.08, _sol(p))
	_eboulis(c, 26.0, 40, rng)
	# l'escalier du caveau : un petit édicule de pierre au milieu, une porte sombre
	var ec := c - n * 2.0
	var ge := _sol(ec)
	_pierre(false, 3.0, 0.5)
	_boite(ec - t * 1.9, t * 0.5, n * 1.6, ge - 0.5, ge + 3.2, ge)
	_boite(ec + t * 1.9, t * 0.5, n * 1.6, ge - 0.5, ge + 3.2, ge)
	_boite(ec + n * 1.1, t * 2.4, n * 0.5, ge - 0.5, ge + 3.2, ge)
	_boite(ec, t * 2.4, n * 1.6, ge + 3.2, ge + 3.7, ge + 3.2)
	_collision_boite(ec - t * 1.9, t * 0.5, n * 1.6, ge - 0.5, ge + 3.2)
	_collision_boite(ec + t * 1.9, t * 0.5, n * 1.6, ge - 0.5, ge + 3.2)
	_collision_boite(ec + n * 1.1, t * 2.4, n * 0.5, ge - 0.5, ge + 3.2)
	_porte_noire(ec + n * 0.6, -n, t, 2.8, 3.2, ge - 0.4)
	_entree(s.donjon, ec - n * 0.6, -n, 2.6)

# ---------------------------------------------------------------- refuge du mont Hakoré
func _refuge(s: Dictionary) -> void:
	var rng := _rng(s)
	var ax: Array = _axes(s); var t: Vector3 = ax[0]; var n: Vector3 = ax[1]
	var c := _centre(s)
	_maison({"c": [c.x, c.z], "l": 10.0, "p": 8.0, "angle": float(s.angle), "face": 0, "etages": 2, "rdc": 1, "colombage": 0,
		"crepi": 9, "toit": 3, "plat": 0, "pignon": 1, "pente": 1.15, "debord": 0.7, "volets": 2, "cheminee": 1, "porte": 0.5, "graine": int(s.graine) % 100000})
	# murets de pierre sèche autour de l'enclos
	var hx := t * 13.0; var hz := n * 10.0
	var q := [c - hx - hz, c + hx - hz, c + hx + hz, c - hx + hz]
	for i in 4:
		var a2: Vector3 = q[i]; var b2: Vector3 = q[(i + 1) % 4]
		var L := (b2 - a2).length(); var tl := (b2 - a2) / L
		var nseg := int(L / 2.0)
		for k in nseg:
			if i == 0 and absf(float(k) - float(nseg) * 0.5) < 1.6: continue      # la barrière de l'enclos, devant
			var p := a2 + tl * (2.0 * (float(k) + 0.5))
			var gp := _sol(p)
			_pierre(false, 2.0, rng.randf())
			_boite(p, tl * 1.0, Vector3(-tl.z, 0, tl.x) * 0.35, gp - 0.4, gp + 0.9 + rng.randf() * 0.2, gp)
			_collision_boite(p, tl * 1.0, Vector3(-tl.z, 0, tl.x) * 0.35, gp - 0.4, gp + 1.0)
	# le tas de bois, contre le mur
	var bc := c + t * 6.2
	_style(BOIS, 0, 0, 0, 1.0, 0.4)
	for k in 5:
		var gp := _sol(bc + n * (float(k) - 2.0) * 0.9)
		_boite(bc + n * (float(k) - 2.0) * 0.9, t * 0.6, n * 0.42, gp, gp + 0.6 + 0.45 * float(k % 3), gp)

# ---------------------------------------------------------------- manoir abandonné
func _manoir(s: Dictionary) -> void:
	var rng := _rng(s)
	var ax: Array = _axes(s); var t: Vector3 = ax[0]; var n: Vector3 = ax[1]
	var c := _centre(s)
	var a := float(s.angle)
	var gr := int(s.graine) % 100000
	# corps principal et deux ailes en retour
	var corps_m := {"c": [c.x, c.z], "l": 30.0, "p": 13.0, "angle": a, "face": 0, "etages": 3, "rdc": 1, "colombage": 0,
		"crepi": 5, "toit": 3, "plat": 0, "pignon": 0, "pente": 1.25, "debord": 0.4, "volets": 3, "cheminee": 1, "porte": 0.5, "graine": gr}
	_maison(corps_m)
	for sg: float in [-1.0, 1.0]:
		var wc := c + t * (15.0 + 5.5) * sg - n * 4.0
		_maison({"c": [wc.x, wc.z], "l": 11.0, "p": 21.0, "angle": a, "face": 0, "etages": 3, "rdc": 1, "colombage": 0,
			"crepi": 5, "toit": 3, "plat": 0, "pignon": 1, "pente": 1.25, "debord": 0.4, "volets": 3, "cheminee": 1, "porte": 0.3, "graine": gr + 7 + int(sg)})
	# la porte du manoir (le même choix que _maison)
	var hx := t * 15.0; var hz := n * 6.5
	var murs := [[c - hx - hz, c + hx - hz, -n], [c + hx - hz, c + hx + hz, t], [c + hx + hz, c - hx + hz, n], [c - hx + hz, c - hx - hz, -t]]
	var g := _sol_rect(c, hx, hz)
	var po: Array = _choisir_porte(murs, 0, 0.5, g.x, 3.6, 2.6, 2.0)
	if int(po[0]) >= 0:
		var m: Array = murs[int(po[0])]
		var a0: Vector3 = m[0]; var a1: Vector3 = m[1]
		var L := (a1 - a0).length(); var nw := maxi(1, int(floor(L / 2.6))); var sp := L / float(nw)
		var pd := a0 + (a1 - a0) * ((float(po[1]) + 0.5) * sp / L)
		_entree(s.donjon, pd, m[2], 2.2)
	# le mur du parc, avec sa grille d'entrée
	var gx := t * 40.0; var gz := n * 30.0
	var cc := c + n * 6.0
	var q := [cc - gx - gz, cc + gx - gz, cc + gx + gz, cc - gx + gz]
	for i in 4:
		var a2: Vector3 = q[i]; var b2: Vector3 = q[(i + 1) % 4]
		var Lm := (b2 - a2).length(); var tl := (b2 - a2) / Lm
		var nseg := int(Lm / 3.0)
		for k in nseg:
			if i == 0 and absf(float(k) - float(nseg) * 0.5 + 0.5) < 1.2: continue
			var p := a2 + tl * (3.0 * (float(k) + 0.5))
			var gp := _sol(p)
			_pierre(false, 3.0, rng.randf())
			var hm := 2.4 if rng.randf() > 0.12 else rng.randf_range(0.6, 1.6)
			_boite(p, tl * 1.5, Vector3(-tl.z, 0, tl.x) * 0.3, gp - 0.6, gp + hm, gp)
			_collision_boite(p, tl * 1.5, Vector3(-tl.z, 0, tl.x) * 0.3, gp - 0.6, gp + hm)
	# piliers de la grille
	for sg: float in [-1.0, 1.0]:
		var p := cc - gz + t * 4.6 * sg
		var gp := _sol(p)
		_pierre(false, 1.2, 0.5)
		_boite(p, t * 0.6, n * 0.6, gp - 0.5, gp + 3.6, gp)
		_boite(p, t * 0.75, n * 0.75, gp + 3.6, gp + 3.9, gp + 3.6)
		_collision_boite(p, t * 0.6, n * 0.6, gp - 0.5, gp + 3.6)
	_eboulis(c - n * 18.0, 16.0, 10, rng)

# ---------------------------------------------------------------- ruines du sud (un temple)
func _ruines(s: Dictionary) -> void:
	var rng := _rng(s)
	var ax: Array = _axes(s); var t: Vector3 = ax[0]; var n: Vector3 = ax[1]
	var c := _centre(s)
	_choisir(c.x, c.z)
	var hx := t * 17.0; var hz := n * 10.0
	var g := _sol_rect(c, hx, hz)
	var y := g.x + 1.0
	_pierre(false, 34.0, 0.3)
	_boite(c, hx, hz, g.y - 1.0, y, y - 1.0)
	_boite(c, hx - t * 0.9 + t * 0.0, hz - n * 0.9, y, y + 0.35, y)
	_collision_boite(c, hx, hz, g.y - 1.0, y + 0.35)
	var yc := y + 0.35
	# deux rangées de colonnes, beaucoup brisées
	for sg: float in [-1.0, 1.0]:
		for k in 8:
			var p := c + t * (-14.0 + 4.0 * float(k)) + n * 7.6 * sg
			if rng.randf() < 0.12: continue
			var h := 8.5 if rng.randf() < 0.35 else rng.randf_range(1.2, 6.5)
			_pierre(false, 1.0, rng.randf())
			_colonne(p, 0.75, yc, yc + h, h > 8.0)
	# un morceau d'architrave sur deux colonnes debout
	_pierre(false, 9.0, 0.6)
	var ac := c + t * 8.0 + n * 7.6
	_boite(ac, t * 4.8, n * 0.9, yc + 8.95, yc + 10.0, yc + 8.95)
	# le fond du temple (le naos), en ruine
	var nq := [c - t * 6.0 - n * 4.0, c + t * 6.0 - n * 4.0, c + t * 6.0 + n * 4.0, c - t * 6.0 + n * 4.0]
	for i in 4:
		_mur_ruine(nq[i], nq[(i + 1) % 4], yc, yc - 0.3, 6.0, 0.8, rng)
	# tambours de colonnes tombés
	for k in 9:
		var p := c + t * rng.randf_range(-22.0, 22.0) + n * rng.randf_range(-16.0, 16.0)
		var b := rng.randf() * PI
		var dv := Vector3(cos(b), 0, sin(b))
		var gp := maxf(_sol(p), yc if absf((p - c).dot(t)) < 17.0 and absf((p - c).dot(n)) < 10.0 else -1e9)
		_pierre(false, 1.5, rng.randf())
		_poutre(Vector3(p.x, gp + 0.7, p.z) - dv * 0.9, Vector3(p.x, gp + 0.7, p.z) + dv * 0.9, 1.4)
	_eboulis(c, 30.0, 25, rng)

# ---------------------------------------------------------------- cité de Nirvanis
func _nirvanis(s: Dictionary) -> void:
	var rng := _rng(s)
	var ax: Array = _axes(s); var t: Vector3 = ax[0]; var n: Vector3 = ax[1]
	var c := _centre(s)
	_choisir(c.x, c.z)
	# le grand temple à degrés, au centre
	var g := _sol_rect(c, t * 20.0, n * 20.0)
	var y := g.y - 1.0
	var etages := [[20.0, 7.0], [14.5, 6.0], [9.5, 5.5]]
	var yb := g.x
	for e in etages:
		var r: float = e[0]; var h: float = e[1]
		_style(CATH, 1, 0, 0, r * 2.0, 0.3)
		_boite(c, t * r, n * r, y, yb + h, yb, true)
		_collision_boite(c, t * r, n * r, y, yb + h)
		y = yb + h; yb = yb + h
	# le sanctuaire du sommet et sa flèche
	_style(CATH, 2, 0, 0, 10.0, 0.5)
	_boite(c, t * 4.5, n * 4.5, yb, yb + 7.0, yb, false)
	_fleche(c, 4.8, yb + 7.0, 12.0, 2, t, n)
	_collision_boite(c, t * 4.5, n * 4.5, yb, yb + 7.0)
	# la porte du temple, face au chemin, avec deux braseros
	var pf := c - n * 20.0
	var gp := _sol(pf)
	_style(CATH, 4 + 32, 0, 0, 12.0, 0.5)
	_mur(pf - t * 6.0 - n * 0.05, pf + t * 6.0 - n * 0.05, g.y - 1.0, g.x + 7.0, gp, -n)
	_perron(pf, -n, t, gp, gp + 0.05, 4.0)
	_entree(s.donjon, pf, -n, 3.0)
	for sg: float in [-1.0, 1.0]:
		_brasero(pf - n * 5.0 + t * 5.0 * sg, 0.3 + sg)
	# les flèches de Nirvana, en cercle autour du temple (certaines brisées)
	for k in 10:
		var a := TAU * (float(k) + rng.randf() * 0.4) / 10.0
		var r := rng.randf_range(62.0, 112.0)
		var p := c + (t * cos(a) + n * sin(a)) * r
		var rr := rng.randf_range(2.6, 5.0)
		var h := rng.randf_range(28.0, 72.0)
		var gg := _sol_rect(p, t * rr, n * rr)
		var brisee := rng.randf() < 0.35
		if brisee: h *= rng.randf_range(0.35, 0.6)
		_style(CATH, 1, 0, 0, rr * 2.0, rng.randf())
		_colonne(p, rr, gg.y - 1.0, gg.x + h, false)
		if not brisee:
			_fleche(p, rr * 1.08, gg.x + h, rr * 3.5, 3, t, n)
	# l'enceinte de la cité, en ruine
	for k in 28:
		var a := TAU * float(k) / 28.0
		if rng.randf() < 0.3: continue
		var p0 := c + (t * cos(a) + n * sin(a)) * 132.0
		var p1 := c + (t * cos(a + TAU / 28.0) + n * sin(a + TAU / 28.0)) * 132.0
		var gm := minf(_sol(p0), _sol(p1))
		_mur_ruine(p0, p1, maxf(_sol(p0), _sol(p1)), gm - 1.0, 5.5, 1.6, rng)
	_eboulis(c, 120.0, 60, rng)

# ---------------------------------------------------------------- cimetière des dragons
func _dragon(p: Vector3, dir: float, L: float, rng: RandomNumberGenerator) -> void:
	_choisir(p.x, p.z)
	var d := Vector3(cos(dir), 0.0, sin(dir)); var o := Vector3(-d.z, 0.0, d.x)
	var courbe := rng.randf_range(-0.5, 0.5)
	var nv := 26
	var pts := []
	for k in nv:
		var u := float(k) / float(nv - 1)
		var q := p + d * (u - 0.5) * L + o * (sin(u * PI * 1.3) * courbe * L * 0.25)
		var e := sin(clampf(u * 1.25, 0.0, 1.0) * PI) * 1.8 + 0.6      # le dos se soulève au milieu
		q.y = _sol(q) + e
		pts.append(q)
	_style(OS_, 0, 0, 0, 1.0, rng.randf())
	for k in nv - 1:
		var w := lerpf(1.6, 0.35, float(k) / float(nv - 1)) if k > 4 else 1.3
		_poutre(pts[k], pts[k + 1], w)
	# côtes : des arcs de part et d'autre du dos
	for k in range(5, 15):
		var q: Vector3 = pts[k]
		var dd: Vector3 = ((pts[k + 1] as Vector3) - (pts[k - 1] as Vector3)).normalized()
		var side := Vector3(-dd.z, 0.0, dd.x)
		var hr := lerpf(6.5, 4.0, absf(float(k) - 9.5) / 5.0) * L / 50.0
		for sg: float in [-1.0, 1.0]:
			var prev := q
			for j in range(1, 6):
				var aa := float(j) / 5.0 * PI * 0.62
				var r := Vector3(side.x * sg * sin(aa) * hr, cos(aa) * hr * 0.55 - hr * 0.1, side.z * sg * sin(aa) * hr)
				var nxt := q + r
				nxt.y = maxf(nxt.y, _sol(nxt) + 0.1)
				_poutre(prev, nxt, 0.32)
				prev = nxt
	# le crâne, la mâchoire et les cornes
	var tete: Vector3 = pts[1] - d * 3.0
	tete.y = _sol(tete) + 1.4
	var dt := ((pts[0] as Vector3) - (pts[2] as Vector3)).normalized()
	_poutre(tete - dt * 1.5, tete + dt * 3.5, 2.6)
	_poutre(tete + dt * 0.5 - Vector3(0, 1.0, 0), tete + dt * 4.5 - Vector3(0, 0.9, 0), 1.2)
	for sg: float in [-1.0, 1.0]:
		var sd := Vector3(-dt.z, 0.0, dt.x) * sg
		_poutre(tete - dt * 1.0 + sd * 0.9 + Vector3(0, 1.0, 0), tete - dt * 4.0 + sd * 1.8 + Vector3(0, 2.6, 0), 0.45)
	_collision_boite(tete + dt * 1.0, dt * 2.6, Vector3(-dt.z, 0, dt.x) * 1.3, tete.y - 1.6, tete.y + 1.3)
	# pattes et ailes repliées
	for k in [7, 12]:
		for sg: float in [-1.0, 1.0]:
			var q: Vector3 = pts[k]
			var f := q + Vector3(-d.z, 0, d.x) * sg * 4.0
			f.y = _sol(f) + 0.2
			_poutre(q, f, 0.7)
	for sg: float in [-1.0, 1.0]:
		var q: Vector3 = pts[8]
		# ailes repliées, couchées sur le sol
		var w0 := q + Vector3(-d.z, 0, d.x) * sg * 2.5 + Vector3(0, 1.2, 0)
		var w1 := w0 + Vector3(-d.z, 0, d.x) * sg * L * 0.2 - d * L * 0.06
		w1.y = _sol(w1) + 1.8
		_poutre(q, w0, 0.6); _poutre(w0, w1, 0.45)
		for j in 4:
			var tip := w1 - d * (float(j) * L * 0.08 + L * 0.05) + Vector3(-d.z, 0, d.x) * sg * L * (0.08 - 0.02 * float(j))
			tip.y = _sol(tip) + 0.25
			_poutre(w1, tip, 0.22)
	for k in range(2, nv - 2, 2):
		var q: Vector3 = pts[k]
		_collision_boite(q, d * 1.1, o * 0.9, _sol(q) - 0.2, q.y + 0.6)

func _dragons(s: Dictionary) -> void:
	var rng := _rng(s)
	var c := _centre(s)
	_choisir(c.x, c.z)
	for k in 4:
		var a := TAU * float(k) / 4.0 + rng.randf_range(-0.5, 0.5)
		var r := rng.randf_range(15.0, 80.0) if k > 0 else 0.0
		_dragon(c + Vector3(cos(a), 0, sin(a)) * r, rng.randf() * TAU, rng.randf_range(42.0, 64.0), rng)
	# os épars et rochers
	_style(OS_, 0, 0, 0, 1.0, 0.5)
	for k in 50:
		var a := rng.randf() * TAU; var r := 100.0 * sqrt(rng.randf())
		var p := c + Vector3(cos(a), 0, sin(a)) * r
		var b := rng.randf() * TAU
		var dv := Vector3(cos(b), 0, sin(b)) * rng.randf_range(0.8, 2.6)
		var gp := _sol(p) + 0.15
		_poutre(Vector3(p.x, gp, p.z) - dv, Vector3(p.x, gp + rng.randf_range(-0.1, 0.5), p.z) + dv, rng.randf_range(0.18, 0.4))
	_choisir(c.x, c.z)
	_eboulis(c, 110.0, 40, rng)

# ---------------------------------------------------------------- tour du Paradis
func _tour_paradis(s: Dictionary) -> void:
	var rng := _rng(s)
	var ax: Array = _axes(s); var t: Vector3 = ax[0]; var n: Vector3 = ax[1]
	var c := _centre(s)
	_choisir(c.x, c.z)
	var g := _sol_rect(c, t * 22.0, n * 22.0)
	var pf := c - n * 22.0
	var gp := _sol_devant(pf, -n)
	var base := maxf(gp + 0.3, g.x - 4.0)
	var bas := minf(g.y, gp) - 3.0
	_perron(pf, -n, t, gp, base, 8.0)
	# six étages qui se resserrent, des contreforts aux angles, des fenêtres hautes (vitraux la nuit)
	var r := 22.0; var y0 := base
	for e in 6:
		var h := 42.0 - float(e) * 3.0
		var q := [c - t * r - n * r, c + t * r - n * r, c + t * r + n * r, c - t * r + n * r]
		for i in 4:
			var a2: Vector3 = q[i]; var b2: Vector3 = q[(i + 1) % 4]
			var mid := (a2 + b2) * 0.5 - c
			var bits := 8 if e > 0 else (4 if i == 0 else 1)
			_style(CATH, bits, 0, 0, (b2 - a2).length(), 0.1 * float(e) + 0.02 * float(i))
			_mur(a2, b2, bas if e == 0 else y0, y0 + h, y0, Vector3(mid.x, 0, mid.z))
		_collision_boite(c, t * r, n * r, bas if e == 0 else y0, y0 + h)
		# corniche et contreforts
		_pierre(false, r * 2.0, 0.2)
		_boite(c, t * (r + 0.6), n * (r + 0.6), y0 + h - 0.8, y0 + h, y0 + h - 0.8)
		for sx: float in [-1.0, 1.0]:
			for sz: float in [-1.0, 1.0]:
				var bc := c + t * (r - 0.4) * sx + n * (r - 0.4) * sz
				_boite(bc, t * 1.6, n * 1.6, bas if e == 0 else y0, y0 + h + 2.5, y0)
				_fleche(bc, 1.7, y0 + h + 2.5, 5.0, 3, t, n)
		y0 += h
		r -= 2.4
	# la couronne : une plate-forme et une grande flèche
	_pierre(false, r * 2.0, 0.7)
	_boite(c, t * (r + 1.5), n * (r + 1.5), y0, y0 + 1.2, y0)
	_style(CATH, 2, 0, 0, r * 1.2, 0.6)
	_boite(c, t * (r * 0.6), n * (r * 0.6), y0 + 1.2, y0 + 10.0, y0 + 1.2, false)
	_fleche(c, r * 0.62, y0 + 10.0, 34.0, 3, t, n)
	_entree(s.donjon, pf, -n, 4.5)
	for sg: float in [-1.0, 1.0]:
		_brasero(pf - n * 9.0 + t * 7.0 * sg, 0.7 + sg)
	_eboulis(c, 55.0, 18, rng)

# ---------------------------------------------------------------- tombe du premier maître
func _tombe(s: Dictionary) -> void:
	var rng := _rng(s)
	var ax: Array = _axes(s); var t: Vector3 = ax[0]; var n: Vector3 = ax[1]
	var c := _centre(s)
	_choisir(c.x, c.z)
	var g := _sol_rect(c, t * 5.0, n * 5.0)
	# une petite terrasse de pierre, la tombe et sa stèle
	_pierre(false, 10.0, 0.3)
	_boite(c, t * 5.0, n * 5.0, g.y - 1.0, g.x + 0.35, g.x)
	_collision_boite(c, t * 5.0, n * 5.0, g.y - 1.0, g.x + 0.35)
	var y := g.x + 0.35
	_pierre(false, 2.0, 0.6)
	_boite(c, t * 0.9, n * 1.7, y, y + 0.45, y)
	_boite(c + n * 1.9, t * 0.85, n * 0.22, y, y + 1.7, y)
	_boite(c + n * 1.9, t * 0.35, n * 0.22, y + 1.7, y + 2.3, y + 1.7)
	_boite(c + n * 1.9, t * 0.7, n * 0.22, y + 1.95, y + 2.15, y + 1.95)
	_collision_boite(c + n * 1.9, t * 0.85, n * 0.22, y, y + 2.3)
	# l'arbre immense qui veille sur la tombe
	if foret_ref:
		var ta := c + n * 11.0 + t * 3.0
		_arbres([{"c": [ta.x, ta.z], "v": 0, "echelle": 2.6}], foret_ref)
	# quelques fleurs de pierre : des bornes en cercle
	for k in 8:
		var a := TAU * float(k) / 8.0
		var p := c + (t * cos(a) + n * sin(a)) * 7.5
		var gp := _sol(p)
		_pierre(false, 0.5, rng.randf())
		_boite(p, t * 0.25, n * 0.25, gp - 0.3, gp + 0.7, gp)

# ---------------------------------------------------------------- tour de la Queue du Corbeau
func _tour_corbeau(s: Dictionary) -> void:
	var rng := _rng(s)
	var ax: Array = _axes(s); var t: Vector3 = ax[0]; var n: Vector3 = ax[1]
	var c := _centre(s)
	_choisir(c.x, c.z)
	var r := 7.5
	var g := _sol_rect(c, t * r, n * r)
	var pf := c - n * r
	var gp := _sol_devant(pf, -n)
	var base := maxf(gp + 0.2, g.x - 3.0)
	var bas := minf(g.y, gp) - 2.5
	_perron(pf, -n, t, gp, base, 3.2)
	var h := 64.0
	var q := [c - t * r - n * r, c + t * r - n * r, c + t * r + n * r, c - t * r + n * r]
	for i in 4:
		var a2: Vector3 = q[i]; var b2: Vector3 = q[(i + 1) % 4]
		var mid := (a2 + b2) * 0.5 - c
		if i == 0: _style(CATH, 4 + 16 + 64, 0, 0, r * 2.0, 0.4)
		else: _pierre(true, r * 2.0, 0.4 + 0.1 * float(i))
		_mur(a2, b2, bas, base + h, base, Vector3(mid.x, 0, mid.z))
	_collision_boite(c, t * r, n * r, bas, base + h)
	# l'étage des cloches, les échauguettes et la flèche noire
	_style(CATH, 2 + 64, 0, 0, r * 2.0, 0.5)
	_boite(c, t * (r + 0.03), n * (r + 0.03), base + h - 9.0, base + h - 0.5, base + h - 9.0, false)
	_pierre(true, r * 2.0, 0.6)
	_boite(c, t * (r + 0.8), n * (r + 0.8), base + h, base + h + 1.0, base + h)
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			var bc := c + t * (r + 0.4) * sx + n * (r + 0.4) * sz
			_pierre(true, 2.0, 0.7)
			_boite(bc, t * 1.3, n * 1.3, base + h - 6.0, base + h + 4.0, base + h - 6.0)
			_fleche(bc, 1.4, base + h + 4.0, 6.0, 3, t, n)
	_fleche(c, r + 0.9, base + h + 1.0, 22.0, 3, t, n)
	# les bannières du Corbeau sur la façade
	for k: float in [-1.0, 1.0]:
		var bc := c - n * (r + 0.12) + t * (r * 0.55 * k)
		_style(TOILE, 8, 10, 0, 2.4, 0.5)
		_quad(Vector3((bc - t * 1.2).x, base + 14.0, (bc - t * 1.2).z), Vector3((bc + t * 1.2).x, base + 14.0, (bc + t * 1.2).z),
			Vector3((bc + t * 1.2).x, base + 26.0, (bc + t * 1.2).z), Vector3((bc - t * 1.2).x, base + 26.0, (bc - t * 1.2).z), -n,
			Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1))
	_entree(s.donjon, pf, -n, 2.6)
	_eboulis(c, 26.0, 14, rng, true)

# ---------------------------------------------------------------- cube de Tartare
func _cube(s: Dictionary) -> void:
	var rng := _rng(s)
	var ax: Array = _axes(s); var t: Vector3 = ax[0]; var n: Vector3 = ax[1]
	var c := _centre(s)
	_choisir(c.x, c.z)
	var g := _sol(c)
	var r := 52.0
	var y0 := g + 78.0
	_style(METAL, 0, 0, 0, r * 2.0, 0.3)
	_boite(c, t * r, n * r, y0, y0 + r * 2.0, y0, true)
	# le dessous du cube
	var q := [c - t * r - n * r, c + t * r - n * r, c + t * r + n * r, c - t * r + n * r]
	_quad(Vector3(q[0].x, y0, q[0].z), Vector3(q[1].x, y0, q[1].z), Vector3(q[2].x, y0, q[2].z), Vector3(q[3].x, y0, q[3].z), Vector3.DOWN,
		Vector2(0, 0), Vector2(r * 2.0, 0), Vector2(r * 2.0, r * 2.0), Vector2(0, r * 2.0))
	_collision_boite(c, t * r, n * r, y0, y0 + r * 2.0)
	# un rayon de lumière violette du sol au cube, et le cercle d'entrée
	_style(CRISTAL, 0, 1, 0, 1.0, 0.2)
	for k in 6:
		var a0 := TAU * float(k) / 6.0; var a1 := TAU * float(k + 1) / 6.0
		var p0 := c + Vector3(cos(a0), 0, sin(a0)) * 1.6; var p1 := c + Vector3(cos(a1), 0, sin(a1)) * 1.6
		_mur(p0, p1, g, y0, g, (p0 + p1) * 0.5 - c)
	for k in 24:
		var a0 := TAU * float(k) / 24.0; var a1 := TAU * float(k + 1) / 24.0
		var o0 := Vector3(cos(a0), 0, sin(a0)); var o1 := Vector3(cos(a1), 0, sin(a1))
		_quad(c + o0 * 5.0 + Vector3(0, g + 0.06, 0), c + o1 * 5.0 + Vector3(0, g + 0.06, 0), c + o1 * 5.6 + Vector3(0, g + 0.06, 0), c + o0 * 5.6 + Vector3(0, g + 0.06, 0),
			Vector3.UP, Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1))
	# quatre obélisques de métal autour
	for k in 4:
		var a := TAU * float(k) / 4.0 + PI / 4.0
		var p := c + (t * cos(a) + n * sin(a)) * 30.0
		var gp := _sol(p)
		_style(METAL, 0, 0, 0, 3.0, 0.5 + 0.1 * float(k))
		_boite(p, t * 1.4, n * 1.4, gp - 1.0, gp + 16.0, gp)
		_fleche(p, 1.4, gp + 16.0, 4.0, 3, t, n)
		_collision_boite(p, t * 1.4, n * 1.4, gp - 1.0, gp + 16.0)
	var l := OmniLight3D.new(); l.light_color = Color(0.7, 0.3, 1.0); l.light_energy = 3.0; l.omni_range = 26.0
	l.position = c + Vector3(0, g + 4.0, 0); add_child(l)
	_entree(s.donjon, c - n * 0.0, -n, 4.0)
	_eboulis(c, 60.0, 16, rng, true)

# ---------------------------------------------------------------- sanctuaire des Aurores (les Abysses de Cristal)
func _sanctuaire(s: Dictionary) -> void:
	var rng := _rng(s)
	var ax: Array = _axes(s); var t: Vector3 = ax[0]; var n: Vector3 = ax[1]
	var c := _centre(s)
	_choisir(c.x, c.z)
	# un cercle de pierres levées, des linteaux sur certaines
	var pierres := []
	for k in 12:
		var a := TAU * float(k) / 12.0
		var p := c + (t * cos(a) + n * sin(a)) * 13.0
		var gp := _sol(p)
		var h := rng.randf_range(3.6, 5.2)
		var tg := (t * -sin(a) + n * cos(a))
		_pierre(false, 1.6, rng.randf())
		_boite(p, tg * 0.9, (t * cos(a) + n * sin(a)) * 0.55, gp - 0.6, gp + h, gp)
		_collision_boite(p, tg * 0.9, (t * cos(a) + n * sin(a)) * 0.55, gp - 0.6, gp + h)
		pierres.append([p, gp + h])
	for k in range(0, 12, 3):
		var a2: Array = pierres[k]; var b2: Array = pierres[(k + 1) % 12]
		var y := minf(float(a2[1]), float(b2[1]))
		_pierre(false, 4.0, 0.5)
		_poutre(Vector3((a2[0] as Vector3).x, y + 0.35, (a2[0] as Vector3).z), Vector3((b2[0] as Vector3).x, y + 0.35, (b2[0] as Vector3).z), 0.8)
	# l'autel et les cristaux
	var gc := _sol(c)
	_pierre(false, 2.0, 0.3)
	_boite(c, t * 1.4, n * 0.9, gc - 0.4, gc + 1.1, gc)
	_collision_boite(c, t * 1.4, n * 0.9, gc - 0.4, gc + 1.1)
	for k in 7:
		var a := rng.randf() * TAU; var r := rng.randf_range(4.0, 10.0)
		var p := c + (t * cos(a) + n * sin(a)) * r
		_cristal(p, _sol(p) - 0.3, rng.randf_range(1.5, 3.8), rng.randf_range(0.3, 0.7), rng)
	# l'escalier qui descend aux Abysses : un portique de pierre et une ouverture sombre, entre deux pierres,
	# du côté où le sol est le plus doux (on y va depuis le cercle)
	var gc0 := _sol(c)
	var best := 1e9; var rad := n
	for k in 12:
		var a := TAU * (float(k) + 0.5) / 12.0
		var dv := t * cos(a) + n * sin(a)
		var sc := absf(_sol(c + dv * 19.5) - gc0) + absf(_sol(c + dv * 16.0) - _sol(c + dv * 19.5)) * 2.0
		if sc < best: best = sc; rad = dv
	n = rad; t = Vector3(n.z, 0.0, -n.x)
	var ec := c + n * 19.5
	var ge := _sol(ec)
	_pierre(false, 3.0, 0.8)
	for sg: float in [-1.0, 1.0]:
		_boite(ec + t * 2.2 * sg, t * 0.6, n * 0.6, ge - 0.6, ge + 4.0, ge)
		_collision_boite(ec + t * 2.2 * sg, t * 0.6, n * 0.6, ge - 0.6, ge + 4.0)
	_poutre(ec - t * 3.0 + Vector3(0, ge + 4.3, 0), ec + t * 3.0 + Vector3(0, ge + 4.3, 0), 0.9)
	_porte_noire(ec, -n, t, 3.4, 3.8, ge - 0.2)
	_style(ROCHE, 1, 1, 0, 4.0, 0.2)
	_boite(ec + n * 1.0, t * 1.75, n * 0.9, ge - 0.6, ge + 3.9, ge)
	var l := OmniLight3D.new(); l.light_color = Color(0.35, 0.8, 1.0); l.light_energy = 2.2; l.omni_range = 18.0
	l.position = c + Vector3(0, gc + 3.0, 0); add_child(l)
	_entree(s.donjon, ec - n * 0.3, -n, 3.0)

## cristal : un prisme à six pans terminé en pointe
func _cristal(p: Vector3, y: float, h: float, r: float, rng: RandomNumberGenerator, coul := 0) -> void:
	_style(CRISTAL, 0, coul, 0, 1.0, rng.randf())
	var pts := []
	for k in 6:
		var a := TAU * float(k) / 6.0
		pts.append(p + Vector3(cos(a), 0, sin(a)) * r)
	var top := Vector3(p.x, y + h + r * 1.4, p.z) + Vector3(rng.randf_range(-0.3, 0.3), 0, rng.randf_range(-0.3, 0.3)) * h * 0.2
	for k in 6:
		var a2: Vector3 = pts[k]; var b2: Vector3 = pts[(k + 1) % 6]
		_mur(a2, b2, y, y + h, y, (a2 + b2) * 0.5 - p)
		_tri(Vector3(a2.x, y + h, a2.z), Vector3(b2.x, y + h, b2.z), top, (a2 + b2) * 0.5 - p + Vector3(0, 0.5, 0), Vector2(0, 0), Vector2(r, 0), Vector2(r * 0.5, r * 1.4))

# ---------------------------------------------------------------- temple de la Lune (Galunéa)
func _temple_lune(s: Dictionary) -> void:
	var rng := _rng(s)
	var ax: Array = _axes(s); var t: Vector3 = ax[0]; var n: Vector3 = ax[1]
	var c := _centre(s)
	_choisir(c.x, c.z)
	var hx := t * 10.0; var hz := n * 14.0
	var g := _sol_rect(c, hx, hz + n * 5.0)
	var pf := c - hz - n * 5.0
	var gp := _sol_devant(pf, -n)
	var base := maxf(gp + 0.3, g.x - 3.0)
	var bas := minf(g.y, gp) - 2.0
	_perron(pf, -n, t, gp, base, 9.0)
	# soubassement et cella
	_pierre(false, 20.0, 0.2)
	_boite(c - n * 2.5, hx + t * 1.0, hz + n * 3.5, bas, base, base - 1.0)
	_collision_boite(c - n * 2.5, hx + t * 1.0, hz + n * 3.5, bas, base)
	var hm := 11.0
	var q := [c - hx - hz, c + hx - hz, c + hx + hz, c - hx + hz]
	for i in 4:
		var a2: Vector3 = q[i]; var b2: Vector3 = q[(i + 1) % 4]
		var mid := (a2 + b2) * 0.5 - c
		_style(CATH, (4 + 16) if i == 0 else 1, 0, 0, (b2 - a2).length(), 0.2 + 0.1 * float(i))
		_mur(a2, b2, base, base + hm, base, Vector3(mid.x, 0, mid.z))
	_collision_boite(c, hx, hz, base, base + hm)
	# portique de six colonnes et fronton
	for k in 6:
		var p := c - hz - n * 4.0 + t * (-8.75 + 3.5 * float(k))
		_pierre(false, 1.0, 0.5)
		_colonne(p, 0.6, base, base + hm - 0.6, true)
	_pierre(false, 22.0, 0.4)
	_boite(c - n * 2.5, hx + t * 1.0, hz + n * 3.5, base + hm, base + hm + 1.0, base + hm)
	var hr := 4.2
	for sg: float in [-1.0, 1.0]:
		var e := c - n * 2.5 + (hz + n * 3.5) * sg
		_style(PIERRE, 0, 0, 0, 22.0, 0.6)
		_tri(Vector3((e - hx - t).x, base + hm + 1.0, (e - hx - t).z), Vector3((e + hx + t).x, base + hm + 1.0, (e + hx + t).z), Vector3(e.x, base + hm + 1.0 + hr, e.z), n * sg,
			Vector2(0, 0), Vector2(22.0, 0), Vector2(11.0, hr))
	_toit(c - n * 2.5, hz + n * 3.5, hx + t * 1.0, base + hm + 1.0, hr, 0.4, 5, 0.3, 0.1)
	# la lune : un disque de cristal pâle au fronton
	var mc := c - hz - n * 6.62 + Vector3(0, base + hm + 2.4, 0)
	_style(CRISTAL, 0, 0, 0, 1.0, 0.4)
	for k in 20:
		var a0 := TAU * float(k) / 20.0; var a1 := TAU * float(k + 1) / 20.0
		var p0 := mc + (t * cos(a0) + Vector3.UP * sin(a0)) * 1.3; var p1 := mc + (t * cos(a1) + Vector3.UP * sin(a1)) * 1.3
		_tri(mc, p0, p1, -n, Vector2(0.5, 0.5), Vector2(0, 0), Vector2(1, 0))
	_entree(s.donjon, c - hz, -n, 2.4)
	for sg: float in [-1.0, 1.0]:
		_brasero(pf - n * 3.0 + t * 6.5 * sg, 0.2 + sg)
	_eboulis(c, 30.0, 10, rng)

# ---------------------------------------------------------------- grande grotte de Tenrya
func _grotte(s: Dictionary) -> void:
	var rng := _rng(s)
	var ax: Array = _axes(s); var t: Vector3 = ax[0]; var n: Vector3 = ax[1]
	var c := _centre(s)
	_choisir(c.x, c.z)
	var g := _sol(c)
	# des blocs de roche qui encadrent une bouche sombre, dans le flanc de la colline
	_style(ROCHE, 0, 0, 0, 1.0, 0.3)
	for sg: float in [-1.0, 1.0]:
		for k in 3:
			var p := c + t * (4.2 + float(k) * 1.6) * sg + n * (float(k) * 1.2)
			var gp := _sol(p)
			_boite(p, t * 1.6, n * 2.2, gp - 1.0, g + 7.5 - float(k) * 0.8, gp)
			_collision_boite(p, t * 1.6, n * 2.2, gp - 1.0, g + 7.5 - float(k) * 0.8)
	_boite(c + n * 0.6, t * 6.5, n * 2.6, g + 6.0, g + 9.0, g + 6.0)
	_collision_boite(c + n * 0.6, t * 6.5, n * 2.6, g + 6.0, g + 9.0)
	_style(ROCHE, 1, 1, 0, 1.0, 0.1)
	_boite(c + n * 2.6, t * 3.2, n * 0.6, g - 1.0, g + 6.1, g)
	_porte_noire(c + n * 1.9, -n, t, 6.0, 6.0, g - 0.5)
	for k in 5:
		var p := c - n * rng.randf_range(2.0, 7.0) + t * rng.randf_range(-6.0, 6.0)
		_eboulis(p, 2.5, 2, rng)
	_brasero(c - n * 4.5 + t * 4.0, 0.4)
	_entree(s.donjon, c + n * 1.2, -n, 4.5)
