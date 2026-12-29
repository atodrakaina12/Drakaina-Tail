extends Node3D
class_name Villes
## Les villes (assets/villes/*.json, plans faits par tools/villes/) : maisons, grands bâtiments,
## quais, fontaine, étals, arbres des parcs. Les façades (fenêtres, volets, colombages, pierre,
## portes) et les tuiles sont dessinées par shaders/batiment.gdshader d'après les UV (en mètres)
## et la couleur des sommets (genre de surface, style de la maison).

const ETAGE_RDC := 3.4
const ETAGE := 3.0
const TUILE := 64.0            # les maisons sont regroupées par carreaux (une seule mesh par carreau)

# genres de surface (COLOR.r) lus par le shader
const MUR := 0
const TOIT := 1
const PIERRE := 2              # pierre nue (soubassements, cheminées, quais, tours)
const PIGNON := 3              # triangle de pignon
const BOIS := 4
const CATH := 5                # murs de la cathédrale (grandes fenêtres)
const TOILE := 6               # toiles des étals, bannières
const EAU := 7

var mat: ShaderMaterial
var corps: StaticBody3D
var liste := []                # bâtiments chargés (pour les tests)

class Lot:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	var c := PackedColorArray()

var lots := {}                 # carreau -> Lot
var _lot: Lot
var _col := Color()
var _u2 := Vector2.ZERO

func setup(foret: Node) -> void:
	mat = ShaderMaterial.new(); mat.shader = load("res://shaders/batiment.gdshader")
	mat.set_shader_parameter("bruit", load("res://assets/terrain/bruit.png"))
	corps = StaticBody3D.new(); corps.name = "Murs"; add_child(corps)
	for f in DirAccess.get_files_at("res://assets/villes"):
		if not f.ends_with(".json"): continue
		var d = JSON.parse_string(FileAccess.get_file_as_string("res://assets/villes/" + f))
		if d == null: continue
		_ville(d, foret)
	for k in lots: _finir_lot(k)

func _carreau(x: float, z: float) -> Vector2i:
	return Vector2i(floori(x / TUILE), floori(z / TUILE))

func _choisir(x: float, z: float) -> void:
	var k := _carreau(x, z)
	if not lots.has(k): lots[k] = Lot.new()
	_lot = lots[k]

func _finir_lot(k: Vector2i) -> void:
	var L: Lot = lots[k]
	if L.v.is_empty(): return
	var o := Vector3((k.x + 0.5) * TUILE, 0.0, (k.y + 0.5) * TUILE)
	var loc := PackedVector3Array(); loc.resize(L.v.size())
	for i in L.v.size(): loc[i] = L.v[i] - o
	var arr := []; arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = loc; arr[Mesh.ARRAY_NORMAL] = L.n; arr[Mesh.ARRAY_TEX_UV] = L.uv
	arr[Mesh.ARRAY_TEX_UV2] = L.uv2; arr[Mesh.ARRAY_COLOR] = L.c
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	m.surface_set_material(0, mat)
	var mi := MeshInstance3D.new(); mi.mesh = m; mi.position = o
	mi.visibility_range_end = 7000.0
	add_child(mi)

## couleur des sommets : genre, style (bits), couleurs, étages ; uv2 : longueur du mur, graine
func _style(genre: int, bits: int, couleurs: int, extra: int, longueur: float, graine: float) -> void:
	_col = Color(genre / 255.0, bits / 255.0, couleurs / 255.0, extra / 255.0)
	_u2 = Vector2(longueur, graine)

func _tri(a: Vector3, b: Vector3, c: Vector3, dehors: Vector3, ua: Vector2, ub: Vector2, uc: Vector2) -> void:
	var n := (b - a).cross(c - a)
	if n.length_squared() < 1e-12: return
	n = n.normalized()
	if n.dot(dehors) < 0.0: n = -n
	for t in [[a, ua], [b, ub], [c, uc]]:
		_lot.v.append(t[0]); _lot.n.append(n); _lot.uv.append(t[1]); _lot.uv2.append(_u2); _lot.c.append(_col)

func _quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, dehors: Vector3, ua: Vector2, ub: Vector2, uc: Vector2, ud: Vector2) -> void:
	_tri(a, b, c, dehors, ua, ub, uc)
	_tri(a, c, d, dehors, ua, uc, ud)

## mur vertical de p0 à p1 (au sol), du bas y0 au haut y1 ; u : 0 → longueur, v : hauteur au-dessus de base
func _mur(p0: Vector3, p1: Vector3, y0: float, y1: float, base: float, dehors: Vector3) -> void:
	var L := Vector2(p1.x - p0.x, p1.z - p0.z).length()
	_quad(Vector3(p0.x, y0, p0.z), Vector3(p1.x, y0, p1.z), Vector3(p1.x, y1, p1.z), Vector3(p0.x, y1, p0.z), dehors,
		Vector2(0.0, y0 - base), Vector2(L, y0 - base), Vector2(L, y1 - base), Vector2(0.0, y1 - base))

## boîte : centre au sol (x, z), axes horizontaux ax, az (demi-longueurs comprises), du bas y0 au haut y1
func _boite(c: Vector3, ax: Vector3, az: Vector3, y0: float, y1: float, base: float, dessus := true) -> void:
	var p := [c - ax - az, c + ax - az, c + ax + az, c - ax + az]
	for i in 4:
		var a: Vector3 = p[i]; var b: Vector3 = p[(i + 1) % 4]
		var mid := (a + b) * 0.5 - c
		_mur(a, b, y0, y1, base, Vector3(mid.x, 0, mid.z))
	if dessus:
		var lx := ax.length() * 2.0; var lz := az.length() * 2.0
		_quad(Vector3(p[0].x, y1, p[0].z), Vector3(p[1].x, y1, p[1].z), Vector3(p[2].x, y1, p[2].z), Vector3(p[3].x, y1, p[3].z),
			Vector3.UP, Vector2(0, 0), Vector2(lx, 0), Vector2(lx, lz), Vector2(0, lz))

func _collision_boite(c: Vector3, ax: Vector3, az: Vector3, y0: float, y1: float) -> void:
	var cs := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = Vector3(ax.length() * 2.0, y1 - y0, az.length() * 2.0)
	cs.shape = b
	var bx := ax.normalized(); var bz := az.normalized()
	cs.transform = Transform3D(Basis(bx, Vector3.UP, bz), Vector3(c.x, (y0 + y1) * 0.5, c.z))
	corps.add_child(cs)

## toit à deux pans : rectangle (c, ax le long du faîtage, az en travers), égout à y_egout, hauteur h
func _toit(c: Vector3, ax: Vector3, az: Vector3, y_egout: float, h: float, debord: float, couleur: int, graine: float) -> void:
	var ex := ax.normalized() * (ax.length() + debord)
	var ez := az.normalized() * (az.length() + debord)
	var pente_h := h * (az.length() + debord) / maxf(az.length(), 0.01)
	var y_e := y_egout - (pente_h - h)
	var f0 := c - ex; var f1 := c + ex          # faîtage
	var lz := ez.length(); var lx := ex.length() * 2.0
	var lpan := sqrt(lz * lz + pente_h * pente_h)
	_style(TOIT, 0, couleur, 0, lx, graine)
	for sg: float in [-1.0, 1.0]:
		var e0 := f0 + ez * sg; var e1 := f1 + ez * sg
		_quad(Vector3(e0.x, y_e, e0.z), Vector3(e1.x, y_e, e1.z), Vector3(f1.x, y_egout + h, f1.z), Vector3(f0.x, y_egout + h, f0.z),
			Vector3(ez.x * sg, 2.0, ez.z * sg), Vector2(0.0, 0.0), Vector2(lx, 0.0), Vector2(lx, lpan), Vector2(0.0, lpan))
		# dessous du débord (sombre, vu d'en bas)
		_quad(Vector3(e0.x, y_e - 0.12, e0.z), Vector3(e1.x, y_e - 0.12, e1.z), Vector3(f1.x, y_egout + h - 0.12, f1.z), Vector3(f0.x, y_egout + h - 0.12, f0.z),
			Vector3(-ez.x * sg, -2.0, -ez.z * sg), Vector2(0.0, 0.0), Vector2(lx, 0.0), Vector2(lx, lpan), Vector2(0.0, lpan))

# ---------------------------------------------------------------- une ville
func _ville(d: Dictionary, foret: Node) -> void:
	for b in d.batiments:
		liste.append(b)
		match String(b.type):
			"maison": _maison(b)
			"hotel_de_ville": _hotel_de_ville(b)
			"cathedrale": _cathedrale(b)
			"guilde": _guilde(b)
			"fontaine": _fontaine(b)
			"etal": _etal(b)
	for q in d.quais: _quai(q)
	if foret: _arbres(d.arbres, foret)

func _axes(b: Dictionary) -> Array:
	var a := float(b.angle)
	var t := Vector3(cos(a), 0.0, sin(a)); var n := Vector3(-sin(a), 0.0, cos(a))
	return [t, n]

## hauteurs du sol aux coins d'un rectangle : [plus haut, plus bas]
func _sol_rect(c: Vector3, ax: Vector3, az: Vector3) -> Vector2:
	var hi := -1e9; var lo := 1e9
	for p in [c - ax - az, c + ax - az, c + ax + az, c - ax + az, c]:
		var g := WD.h0(p.x, p.z)
		hi = maxf(hi, g); lo = minf(lo, g)
	return Vector2(hi, lo)

# ---------------------------------------------------------------- maison
func _maison(b: Dictionary) -> void:
	var ax: Array = _axes(b)
	var t: Vector3 = ax[0]; var n: Vector3 = ax[1]
	var c := Vector3(float(b.c[0]), 0.0, float(b.c[1]))
	_choisir(c.x, c.z)
	var hx := t * (float(b.l) * 0.5); var hz := n * (float(b.p) * 0.5)
	var g := _sol_rect(c, hx, hz)
	var base := g.x + 0.12
	var bas := g.y - 1.2
	var et := int(b.etages)
	var haut := base + ETAGE_RDC + ETAGE * float(et - 1)
	var face := int(b.face)
	# façade sur rue : quel mur
	var murs := [[c - hx - hz, c + hx - hz, -n], [c + hx - hz, c + hx + hz, t], [c + hx + hz, c - hx + hz, n], [c - hx + hz, c - hx - hz, -t]]
	var face_mur: int = [0, 2, 3, 1][face]
	var graine := float(int(b.graine) % 1000) / 1000.0
	var bits_base := int(b.rdc) + 2 * int(b.colombage)
	var couleurs := int(b.crepi) * 8 + int(b.volets)
	for i in 4:
		var m: Array = murs[i]
		var bits := bits_base + (4 if i == face_mur else 0)
		var L := ((m[1] as Vector3) - (m[0] as Vector3)).length()
		_style(MUR, bits, couleurs, et, L, graine + 0.1 * i)
		_mur(m[0], m[1], bas, haut, base, m[2])
	# toit : faîtage le long de la rue, ou pignon sur rue
	var long_rue := face <= 1      # rue le long de t
	var ridge_t := long_rue != bool(int(b.pignon))
	var rx := hx if ridge_t else hz
	var rz := hz if ridge_t else hx
	var hroof := rz.length() * float(b.pente) * 1.05
	# pignons (triangles au-dessus des murs du bout)
	for sg: float in [-1.0, 1.0]:
		var e := c + rx * sg
		var p0 := e - rz; var p1 := e + rz
		var Lg := (p1 - p0).length()
		_style(PIGNON, bits_base, couleurs, et, Lg, graine + 0.5 + 0.2 * sg)
		_tri(Vector3(p0.x, haut, p0.z), Vector3(p1.x, haut, p1.z), Vector3(e.x, haut + hroof, e.z), rx * sg,
			Vector2(0.0, haut - base), Vector2(Lg, haut - base), Vector2(Lg * 0.5, haut + hroof - base))
	_toit(c, rx, rz, haut, hroof, 0.35, int(b.toit), graine)
	# cheminée
	if int(b.cheminee) == 1:
		var k := 0.25 + 0.5 * graine
		var cc := c + rx * (k * 2.0 - 1.0) * 0.8 + rz * 0.25
		_style(PIERRE, 0, 0, 0, 0.7, graine)
		_boite(cc, rx.normalized() * 0.32, rz.normalized() * 0.32, haut + hroof * 0.5, haut + hroof + 0.9, base)
	_collision_boite(c, hx, hz, bas, haut + hroof * 0.6)

# ---------------------------------------------------------------- hôtel de ville
func _hotel_de_ville(b: Dictionary) -> void:
	var ax: Array = _axes(b)
	var t: Vector3 = ax[0]; var n: Vector3 = ax[1]
	var c := Vector3(float(b.c[0]), 0.0, float(b.c[1]))
	_choisir(c.x, c.z)
	var hx := t * (float(b.l) * 0.5); var hz := n * (float(b.p) * 0.5)
	var g := _sol_rect(c, hx, hz)
	var base := g.x + 0.3; var bas := g.y - 1.5
	var haut := base + 4.2 * 3.0
	var murs := [[c - hx - hz, c + hx - hz, -n], [c + hx - hz, c + hx + hz, t], [c + hx + hz, c - hx + hz, n], [c - hx + hz, c - hx - hz, -t]]
	for i in 4:
		var m: Array = murs[i]
		_style(MUR, 1 + (4 if i == 0 else 0) + 16, 2 * 8 + 3, 3 + 16, ((m[1] as Vector3) - (m[0] as Vector3)).length(), 0.3 + 0.1 * i)
		_mur(m[0], m[1], bas, haut, base, m[2])
	var hroof := hz.length() * 1.0
	for sg: float in [-1.0, 1.0]:
		var e := c + hx * sg
		_style(PIGNON, 1 + 16, 2 * 8 + 3, 3 + 16, hz.length() * 2.0, 0.7)
		_tri(Vector3((e - hz).x, haut, (e - hz).z), Vector3((e + hz).x, haut, (e + hz).z), Vector3(e.x, haut + hroof, e.z), hx * sg,
			Vector2(0.0, haut - base), Vector2(hz.length() * 2.0, haut - base), Vector2(hz.length(), haut + hroof - base))
	_toit(c, hx, hz, haut, hroof, 0.5, 3, 0.4)
	# beffroi au milieu de la façade (côté place)
	var tc := c - n * (hz.length() - 3.5)
	var tw := 3.4
	_style(PIERRE, 0, 0, 0, tw * 2.0, 0.2)
	_boite(tc, t * tw, n * tw, base - 1.0, haut + 12.0, base, false)
	_style(CATH, 2, 0, 0, tw * 2.0, 0.25)
	_boite(tc, t * (tw - 0.1), n * (tw - 0.1), haut + 4.0, haut + 11.0, haut + 4.0, false)
	_fleche(tc, tw + 0.3, haut + 12.0, 14.0, 3)
	_collision_boite(c, hx, hz, bas, haut + hroof * 0.6)
	_collision_boite(tc, t * tw, n * tw, bas, haut + 12.0)

## flèche (pyramide à 4 pans) posée sur une tour carrée
func _fleche(c: Vector3, r: float, y: float, h: float, couleur: int) -> void:
	var p := [Vector3(-r, 0, -r), Vector3(r, 0, -r), Vector3(r, 0, r), Vector3(-r, 0, r)]
	var top := Vector3(c.x, y + h, c.z)
	_style(TOIT, 1, couleur, 0, r * 2.0, 0.5)
	var lp := sqrt(r * r + h * h)
	for i in 4:
		var a: Vector3 = c + (p[i] as Vector3); var b2: Vector3 = c + (p[(i + 1) % 4] as Vector3)
		a.y = y; b2.y = y
		var mid := (a + b2) * 0.5 - c
		_tri(a, b2, top, Vector3(mid.x, 0.5, mid.z), Vector2(0, 0), Vector2(r * 2.0, 0), Vector2(r, lp))

# ---------------------------------------------------------------- cathédrale Kardéa
func _cathedrale(b: Dictionary) -> void:
	var ax: Array = _axes(b)
	var t: Vector3 = ax[0]; var n: Vector3 = ax[1]
	var c := Vector3(float(b.c[0]), 0.0, float(b.c[1]))
	_choisir(c.x, c.z)
	var W := float(b.l); var Lg := float(b.p)
	# la nef suit n (vers le haut de la pente) ; façade côté rivière (-n)
	var hl := n * (Lg * 0.5)
	var g := _sol_rect(c, t * (W * 0.5), hl)
	var base := g.x + 0.4; var bas := g.y - 2.0
	var nef := t * 7.0; var bas_cote := 6.5
	# bas-côtés (plus bas, toits en appentis)
	for sg: float in [-1.0, 1.0]:
		var cc := c + t * (7.0 + bas_cote * 0.5) * sg
		var hx := t * (bas_cote * 0.5); var hz := hl * 0.92
		var y1 := base + 11.0
		var murs := [[cc - hx - hz, cc + hx - hz, -n], [cc + hx - hz, cc + hx + hz, t], [cc + hx + hz, cc - hx + hz, n], [cc - hx + hz, cc - hx - hz, -t]]
		for i in 4:
			var m: Array = murs[i]
			_style(CATH, 1, 0, 0, ((m[1] as Vector3) - (m[0] as Vector3)).length(), 0.1 * i)
			_mur(m[0], m[1], bas, y1, base, m[2])
		# appentis : du mur de la nef (haut) vers le mur extérieur (bas)
		var e_in := c + t * 7.0 * sg; var e_out := cc + t * (bas_cote * 0.5 + 0.4) * sg
		_style(TOIT, 1, 3, 0, Lg, 0.3)
		var lpan := Vector2((e_out - e_in).length(), 3.5).length()
		_quad(Vector3((e_in - hz).x, y1 + 3.5, (e_in - hz).z), Vector3((e_in + hz).x, y1 + 3.5, (e_in + hz).z),
			Vector3((e_out + hz).x, y1 - 0.3, (e_out + hz).z), Vector3((e_out - hz).x, y1 - 0.3, (e_out - hz).z),
			Vector3(t.x * sg, 2.0, t.z * sg), Vector2(0, lpan), Vector2(Lg, lpan), Vector2(Lg, 0), Vector2(0, 0))
		_collision_boite(cc, hx, hz, bas, y1)
	# nef (haute), toit très pentu
	var y_nef := base + 23.0
	var murs := [[c - nef - hl, c + nef - hl, -n], [c + nef - hl, c + nef + hl, t], [c + nef + hl, c - nef + hl, n], [c - nef + hl, c - nef - hl, -t]]
	for i in 4:
		var m: Array = murs[i]
		_style(CATH, 2 + (4 if i == 0 else 0), 0, 0, ((m[1] as Vector3) - (m[0] as Vector3)).length(), 0.5 + 0.1 * i)
		_mur(m[0], m[1], bas, y_nef, base, m[2])
	var hroof := 7.0 * 1.5
	for sg: float in [-1.0, 1.0]:
		var e := c + hl * sg
		_style(PIGNON, 1 + 16, 0, 0, 14.0, 0.6)
		_tri(Vector3((e - nef).x, y_nef, (e - nef).z), Vector3((e + nef).x, y_nef, (e + nef).z), Vector3(e.x, y_nef + hroof, e.z), hl * sg,
			Vector2(0.0, y_nef - base), Vector2(14.0, y_nef - base), Vector2(7.0, y_nef + hroof - base))
	_toit(c, hl, nef, y_nef, hroof, 0.4, 3, 0.8)
	_collision_boite(c, nef, hl, bas, y_nef + hroof * 0.6)
	# deux tours sur la façade, avec leurs flèches
	for sg: float in [-1.0, 1.0]:
		var tc := c - hl + n * 4.5 + t * 9.0 * sg
		var r := 4.6
		_style(PIERRE, 0, 0, 0, r * 2.0, 0.3 + sg * 0.1)
		_boite(tc, t * r, n * r, bas, base + 38.0, base, false)
		_style(CATH, 2, 0, 0, r * 2.0, 0.7)
		_boite(tc, t * (r - 0.05), n * (r - 0.05), base + 27.0, base + 37.0, base + 27.0, false)
		_fleche(tc, r + 0.2, base + 38.0, 24.0, 3)
		_collision_boite(tc, t * r, n * r, bas, base + 38.0)
	# chevet (abside) : demi-octogone au bout de la nef
	var ac := c + hl
	_style(CATH, 2, 0, 0, 5.4, 0.9)
	var pts := []
	for k in 5:
		var an := PI * float(k) / 4.0
		pts.append(ac + t * (cos(an) * 7.0) + n * (sin(an) * 7.0))
	for k in 4:
		var a: Vector3 = pts[k]; var b2: Vector3 = pts[k + 1]
		var mid := (a + b2) * 0.5 - ac
		_mur(a, b2, bas, base + 19.0, base, mid)
		_style(TOIT, 1, 3, 0, 5.4, 0.9)
		_tri(Vector3(a.x, base + 19.0, a.z), Vector3(b2.x, base + 19.0, b2.z), Vector3(ac.x, base + 27.0, ac.z), Vector3(mid.x, 1.5, mid.z),
			Vector2(0, 0), Vector2(5.4, 0), Vector2(2.7, 9.0))
		_style(CATH, 2, 0, 0, 5.4, 0.9)
	_collision_boite(ac + n * 3.5, t * 7.0, n * 3.5, bas, base + 19.0)

# ---------------------------------------------------------------- maison de la guilde Drakaina Tail
func _guilde(b: Dictionary) -> void:
	var ax: Array = _axes(b)
	var t: Vector3 = ax[0]; var n: Vector3 = ax[1]
	var c := Vector3(float(b.c[0]), 0.0, float(b.c[1]))
	_choisir(c.x, c.z)
	var hx := t * (float(b.l) * 0.5); var hz := n * (float(b.p) * 0.5)
	var g := _sol_rect(c, hx, hz)
	var base := g.x + 0.4; var bas := g.y - 2.0
	var haut := base + 4.0 + 3.6 * 2.0
	# grand corps de bâtiment : rez-de-chaussée de pierre, étages à colombages, façade vers la rivière (-n)
	var murs := [[c - hx - hz, c + hx - hz, -n], [c + hx - hz, c + hx + hz, t], [c + hx + hz, c - hx + hz, n], [c - hx + hz, c - hx - hz, -t]]
	for i in 4:
		var m: Array = murs[i]
		_style(MUR, 1 + 2 + (4 if i == 0 else 0) + 32, 1 * 8 + 1, 3 + 32, ((m[1] as Vector3) - (m[0] as Vector3)).length(), 0.2 + 0.1 * i)
		_mur(m[0], m[1], bas, haut, base, m[2])
	var hroof := hz.length() * 1.15
	for sg: float in [-1.0, 1.0]:
		var e := c + hx * sg
		_style(PIGNON, 1 + 2 + 32, 1 * 8 + 1, 3 + 32, hz.length() * 2.0, 0.6)
		_tri(Vector3((e - hz).x, haut, (e - hz).z), Vector3((e + hz).x, haut, (e + hz).z), Vector3(e.x, haut + hroof, e.z), hx * sg,
			Vector2(0.0, haut - base), Vector2(hz.length() * 2.0, haut - base), Vector2(hz.length(), haut + hroof - base))
	_toit(c, hx, hz, haut, hroof, 0.6, 0, 0.5)
	# avant-corps de l'entrée, avec un pignon sur la façade
	var ec := c - hz - n * 3.0
	var ex := t * 6.0; var ez := n * 3.0
	_style(MUR, 1 + 2 + 4 + 32, 1 * 8 + 1, 2 + 32, 12.0, 0.9)
	_boite(ec, ex, ez, bas, base + 9.0, base, false)
	_style(PIGNON, 1 + 2 + 32, 1 * 8 + 1, 2 + 32, 12.0, 0.95)
	_tri(Vector3((ec - ex - ez).x, base + 9.0, (ec - ex - ez).z), Vector3((ec + ex - ez).x, base + 9.0, (ec + ex - ez).z), Vector3((ec - ez).x, base + 15.0, (ec - ez).z),
		-n, Vector2(0, 9.0), Vector2(12.0, 9.0), Vector2(6.0, 15.0))
	_toit(ec, ez, ex, base + 9.0, 6.0, 0.4, 0, 0.7)
	_collision_boite(ec, ex, ez, bas, base + 9.0)
	# tour de la guilde (au coin), haute, avec sa flèche et ses bannières
	var tc := c + hx - t * 4.5 - hz + n * 4.5
	var r := 4.2
	_style(PIERRE, 0, 0, 0, r * 2.0, 0.4)
	_boite(tc, t * r, n * r, bas, base + 30.0, base, false)
	_style(CATH, 2, 0, 0, r * 2.0, 0.45)
	_boite(tc, t * (r - 0.05), n * (r - 0.05), base + 21.0, base + 29.0, base + 21.0, false)
	_fleche(tc, r + 0.3, base + 30.0, 13.0, 0)
	_collision_boite(tc, t * r, n * r, bas, base + 30.0)
	# bannières de la guilde sur la façade (rouge et or, l'emblème au milieu)
	for k: float in [-1.0, 1.0]:
		var bc := c - hz - n * 0.12 + t * (hx.length() * 0.55 * k)
		_style(TOILE, 8, 0, 0, 2.6, 0.5)
		_quad(Vector3((bc - t * 1.3).x, base + 4.5, (bc - t * 1.3).z), Vector3((bc + t * 1.3).x, base + 4.5, (bc + t * 1.3).z),
			Vector3((bc + t * 1.3).x, haut - 0.6, (bc + t * 1.3).z), Vector3((bc - t * 1.3).x, haut - 0.6, (bc - t * 1.3).z), -n,
			Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1))
	_collision_boite(c, hx, hz, bas, haut + hroof * 0.6)

# ---------------------------------------------------------------- fontaine, étals
func _fontaine(b: Dictionary) -> void:
	var c := Vector3(float(b.c[0]), 0.0, float(b.c[1]))
	_choisir(c.x, c.z)
	var y := WD.h0(c.x, c.z)
	var R := 4.2
	var nseg := 16
	_style(PIERRE, 0, 0, 0, 2.0, 0.1)
	for k in nseg:
		var a0 := TAU * k / nseg; var a1 := TAU * (k + 1) / nseg
		var o0 := Vector3(cos(a0), 0, sin(a0)); var o1 := Vector3(cos(a1), 0, sin(a1))
		var L := 2.0 * PI * R / nseg
		# bord extérieur, intérieur, margelle
		_mur(c + o0 * R, c + o1 * R, y - 0.5, y + 0.65, y, (o0 + o1))
		_mur(c + o1 * (R - 0.45), c + o0 * (R - 0.45), y - 0.2, y + 0.65, y, -(o0 + o1))
		_quad(Vector3((c + o0 * R).x, y + 0.65, (c + o0 * R).z), Vector3((c + o1 * R).x, y + 0.65, (c + o1 * R).z),
			Vector3((c + o1 * (R - 0.45)).x, y + 0.65, (c + o1 * (R - 0.45)).z), Vector3((c + o0 * (R - 0.45)).x, y + 0.65, (c + o0 * (R - 0.45)).z),
			Vector3.UP, Vector2(0, 0), Vector2(L, 0), Vector2(L, 0.45), Vector2(0, 0.45))
		# eau
		_style(EAU, 0, 0, 0, 1.0, 0.0)
		_tri(Vector3(c.x, y + 0.45, c.z), Vector3((c + o0 * (R - 0.45)).x, y + 0.45, (c + o0 * (R - 0.45)).z), Vector3((c + o1 * (R - 0.45)).x, y + 0.45, (c + o1 * (R - 0.45)).z),
			Vector3.UP, Vector2(0, 0), Vector2(1, 0), Vector2(0, 1))
		_style(PIERRE, 0, 0, 0, 2.0, 0.1)
	# colonne et vasque
	_boite(c, Vector3(0.45, 0, 0), Vector3(0, 0, 0.45), y, y + 2.4, y)
	_boite(c, Vector3(1.3, 0, 0), Vector3(0, 0, 1.3), y + 2.0, y + 2.35, y)
	var cs := CollisionShape3D.new(); var cy := CylinderShape3D.new(); cy.radius = R; cy.height = 1.3
	cs.shape = cy; cs.position = Vector3(c.x, y + 0.0, c.z); corps.add_child(cs)

func _etal(b: Dictionary) -> void:
	var ax: Array = _axes(b)
	var t: Vector3 = ax[0]; var n: Vector3 = ax[1]
	var c := Vector3(float(b.c[0]), 0.0, float(b.c[1]))
	_choisir(c.x, c.z)
	var y := WD.h0(c.x, c.z)
	var hx := t * (float(b.l) * 0.5); var hz := n * (float(b.p) * 0.5)
	_style(BOIS, 0, 0, 0, 1.0, 0.3)
	for p in [c - hx - hz, c + hx - hz, c + hx + hz, c - hx + hz]:
		_boite((p as Vector3) * 0.94 + c * 0.06, t * 0.06, n * 0.06, y - 0.2, y + 2.3, y)
	_boite(c - hz * 0.4, hx * 0.92, hz * 0.45, y + 0.85, y + 0.95, y)
	_style(TOILE, int(b.toile), 0, 0, float(b.l), 0.6)
	_quad(Vector3((c - hx - hz * 1.15).x, y + 2.05, (c - hx - hz * 1.15).z), Vector3((c + hx - hz * 1.15).x, y + 2.05, (c + hx - hz * 1.15).z),
		Vector3((c + hx + hz * 1.15).x, y + 2.55, (c + hx + hz * 1.15).z), Vector3((c - hx + hz * 1.15).x, y + 2.55, (c - hx + hz * 1.15).z),
		Vector3.UP, Vector2(0, 0), Vector2(float(b.l), 0), Vector2(float(b.l), 2.0), Vector2(0, 2.0))
	_collision_boite(c - hz * 0.4, hx * 0.92, hz * 0.45, y, y + 0.95)

# ---------------------------------------------------------------- quais : murs de pierre au bord de l'eau
func _quai(q: Dictionary) -> void:
	var pts: Array = q.pts
	for i in pts.size() - 1:
		var a := Vector3(float(pts[i][0]), 0.0, float(pts[i][1])); var c2 := Vector3(float(pts[i + 1][0]), 0.0, float(pts[i + 1][1]))
		var lvl := float(pts[i][2])
		_choisir(a.x, a.z)
		var dirv := (c2 - a); var L := dirv.length()
		if L < 0.1: continue
		dirv /= L
		# côté de l'eau : vers l'axe de la rivière (q.cote : 1 = rive nord, l'eau est au sud)
		var nrm := Vector3(dirv.z, 0, -dirv.x) * (1.0 if int(q.cote) > 0 else -1.0)
		var top := maxf(WD.h0(a.x - nrm.x * 2.0, a.z - nrm.z * 2.0), lvl + 0.8) + 0.25
		var top2 := maxf(WD.h0(c2.x - nrm.x * 2.0, c2.z - nrm.z * 2.0), lvl + 0.8) + 0.25
		_style(PIERRE, 0, 0, 0, L, 0.2)
		var y0 := lvl - 1.8
		_quad(Vector3(a.x, y0, a.z), Vector3(c2.x, y0, c2.z), Vector3(c2.x, top2, c2.z), Vector3(a.x, top, a.z), nrm,
			Vector2(0.0, y0 - lvl), Vector2(L, y0 - lvl), Vector2(L, top2 - lvl), Vector2(0.0, top - lvl))
		# margelle (dessus du mur)
		var b0 := a - nrm * 0.7; var b1 := c2 - nrm * 0.7
		_quad(Vector3(a.x, top, a.z), Vector3(c2.x, top2, c2.z), Vector3(b1.x, top2, b1.z), Vector3(b0.x, top, b0.z), Vector3.UP,
			Vector2(0, 0), Vector2(L, 0), Vector2(L, 0.7), Vector2(0, 0.7))
		_quad(Vector3(b0.x, top, b0.z), Vector3(b1.x, top2, b1.z), Vector3(b1.x, top2 - 2.5, b1.z), Vector3(b0.x, top - 2.5, b0.z), -nrm,
			Vector2(0, 0), Vector2(L, 0), Vector2(L, 2.5), Vector2(0, 2.5))
		_collision_boite((a + c2) * 0.5 - nrm * 0.35, dirv * (L * 0.5), nrm * 0.35, y0, (top + top2) * 0.5)

# ---------------------------------------------------------------- arbres des parcs (dont l'arbre géant)
func _arbres(arbres: Array, foret: Node) -> void:
	if not ("meshes" in foret) or foret.meshes.is_empty(): return
	var groupes := {}
	for a in arbres:
		var v := int(a.v)
		if not groupes.has(v): groupes[v] = []
		var x := float(a.c[0]); var z := float(a.c[1])
		var e := float(a.echelle)
		var tr := Transform3D(Basis(Vector3.UP, fposmod(x * 0.37 + z * 0.11, TAU)).scaled(Vector3(e, e, e)), Vector3(x, WD.h0(x, z) - 0.1, z))
		groupes[v].append(tr)
		# tronc solide
		var cs := CollisionShape3D.new(); var cy := CylinderShape3D.new()
		cy.radius = 0.55 * e; cy.height = 6.0 * e
		cs.shape = cy; cs.position = Vector3(x, WD.h0(x, z) + 3.0 * e, z); corps.add_child(cs)
	for v in groupes:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = foret.meshes[v][0]
		var arr: Array = groupes[v]
		mm.instance_count = arr.size()
		for i in arr.size(): mm.set_instance_transform(i, arr[i])
		var mi := MultiMeshInstance3D.new(); mi.multimesh = mm
		mi.set_instance_shader_parameter("bande", Vector4(-1.0, 0.0, 100000.0, 100001.0))
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		add_child(mi)
