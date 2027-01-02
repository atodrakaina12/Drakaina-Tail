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
const TERRASSE := 8            # toit plat (désert)

var mat: ShaderMaterial
var corps: StaticBody3D        # corps de collision du carreau en cours
var corps_carreaux := {}
var liste := []                # bâtiments chargés (pour les tests)
var portes := []               # portes où l'on entre : {p (seuil), dehors, type, b}
var _portes_case := {}         # case de 32 m -> [indice]
var cheminees := {}            # case de 32 m -> [haut des cheminées]
var resume := []               # pour les sons : {id, cx, cz, r, marches} de chaque ville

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
var _neige := 0                # 2 : neige sur les toits (villes du nord)
var _magnelia := false         # Magnélia : un peu moins d'ardoise

func _porte(b: Dictionary, p: Vector3, base: float, dehors: Vector3) -> void:
	var q := Vector3(p.x, base, p.z)
	var k := Vector2i(floori(q.x / 32.0), floori(q.z / 32.0))
	if not _portes_case.has(k): _portes_case[k] = []
	_portes_case[k].append(portes.size())
	portes.append({"p": q, "dehors": dehors.normalized(), "b": b})

func cheminees_proches(p: Vector3, r: float) -> Array:
	var o := []; var k := Vector2i(floori(p.x / 32.0), floori(p.z / 32.0)); var n := ceili(r / 32.0)
	for dx in range(-n, n + 1):
		for dz in range(-n, n + 1):
			for q: Vector3 in cheminees.get(k + Vector2i(dx, dz), []): if Vector2(q.x - p.x, q.z - p.z).length() < r: o.append(q)
	return o

## la porte la plus proche, à portée de main (vide sinon)
func porte_proche(p: Vector3, r := 1.9) -> Dictionary:
	var best := {}; var bd := r
	var k := Vector2i(floori(p.x / 32.0), floori(p.z / 32.0))
	for dx in range(-1, 2):
		for dz in range(-1, 2):
			for i: int in _portes_case.get(k + Vector2i(dx, dz), []):
				var e: Dictionary = portes[i]
				var q: Vector3 = e.p + (e.dehors as Vector3) * 0.6
				var d := Vector2(q.x - p.x, q.z - p.z).length()
				if String(e.b.type) != "maison": d -= 1.2        # les grandes portes sont larges
				if d < bd and absf(q.y - p.y) < 1.6: bd = d; best = e
	return best

## le grain et le relief photographiés des murs (matières haute définition) ; sans elles, les façades restent comme avant
static func facades(m: ShaderMaterial) -> void:
	var t: TextureLayered = load("res://assets/hd/facades.png") if Hd.voulue() else null
	m.set_shader_parameter("facades", t); m.set_shader_parameter("avec_grain", 1.0 if t else 0.0)

func setup(foret: Node, souffle := Callable()) -> void:
	var t0 := Time.get_ticks_msec()
	mat = ShaderMaterial.new(); mat.shader = load("res://shaders/batiment.gdshader")
	mat.set_shader_parameter("bruit", load("res://assets/terrain/bruit.png"))
	facades(mat)
	var fichiers := DirAccess.get_files_at("res://assets/villes"); var nf := 0
	for f in fichiers:
		nf += 1
		if not f.ends_with(".json"): continue
		var d = JSON.parse_string(FileAccess.get_file_as_string("res://assets/villes/" + f))
		if d == null: continue
		_magnelia = f.begins_with("magnolia")
		_ville(d, foret)
		if souffle.is_valid(): await souffle.call(0.75 * nf / fichiers.size())
	var nv := 0; var nl := 0
	for k in lots:
		nv += (lots[k] as Lot).v.size()
		_finir_lot(k); nl += 1
		if nl % 25 == 0 and souffle.is_valid(): await souffle.call(0.75 + 0.25 * nl / lots.size())
	print("villes : %d bâtiments, %d carreaux, %d sommets, %d ms" % [liste.size(), lots.size(), nv, Time.get_ticks_msec() - t0])

func _carreau(x: float, z: float) -> Vector2i:
	return Vector2i(floori(x / TUILE), floori(z / TUILE))

func _choisir(x: float, z: float) -> void:
	var k := _carreau(x, z)
	if not lots.has(k): lots[k] = Lot.new()
	_lot = lots[k]
	if not corps_carreaux.has(k):
		var cb := StaticBody3D.new(); cb.name = "Murs_%d_%d" % [k.x, k.y]
		cb.set_meta("sol", "pierre")          # perrons, quais, marches : des pas sur la pierre
		add_child(cb)
		corps_carreaux[k] = cb
	corps = corps_carreaux[k]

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
	mi.visibility_range_end = 9000.0
	add_child(mi)

## couleur des sommets : genre, style (bits), couleurs, étages ; uv2 : longueur du mur, graine
func _style(genre: int, bits: int, couleurs: int, extra: int, longueur: float, graine: float) -> void:
	_col = Color(genre / 255.0, bits / 255.0, couleurs / 255.0, extra / 255.0)
	_u2 = Vector2(longueur, graine)

func _tri(a: Vector3, b: Vector3, c: Vector3, dehors: Vector3, ua: Vector2, ub: Vector2, uc: Vector2) -> void:
	var n := (b - a).cross(c - a)
	if n.length_squared() < 1e-12: return
	n = n.normalized()
	# Godot : face avant dans le sens des aiguilles d'une montre (vue de dehors) ;
	# on remet les sommets dans le bon ordre pour que chaque face regarde vers l'extérieur
	if n.dot(dehors) > 0.0:
		var tb := b; b = c; c = tb
		var tu := ub; ub = uc; uc = tu
	else:
		n = -n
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
	var bs := Basis(bx, Vector3.UP, bz)
	if bs.determinant() < 0.0: bs = Basis(bx, Vector3.UP, -bz)      # repère direct (la boîte est symétrique)
	cs.transform = Transform3D(bs, Vector3(c.x, (y0 + y1) * 0.5, c.z))
	corps.add_child(cs)

## toit à deux pans : rectangle (c, ax le long du faîtage, az en travers), égout à y_egout, hauteur h ;
## debord : avancée de l'égout (côtés longs), debord_pignon : avancée au-dessus des pignons
func _toit(c: Vector3, ax: Vector3, az: Vector3, y_egout: float, h: float, debord: float, couleur: int, graine: float, debord_pignon := 0.05) -> void:
	var ex := ax.normalized() * (ax.length() + debord_pignon)
	var nz := az.normalized()
	var lz0 := az.length()
	var ez := nz * (lz0 + debord)
	var y_e := y_egout - h * debord / maxf(lz0, 0.01)        # l'égout descend avec la pente sur l'avancée
	var f0 := c - ex; var f1 := c + ex                        # faîtage
	var lx := ex.length() * 2.0
	var lpan := sqrt((lz0 + debord) * (lz0 + debord) + (h + y_egout - y_e) * (h + y_egout - y_e))
	_style(TOIT, _neige, couleur, 0, lx, graine)
	for sg: float in [-1.0, 1.0]:
		var e0 := f0 + ez * sg; var e1 := f1 + ez * sg
		_quad(Vector3(e0.x, y_e, e0.z), Vector3(e1.x, y_e, e1.z), Vector3(f1.x, y_egout + h, f1.z), Vector3(f0.x, y_egout + h, f0.z),
			Vector3(nz.x * sg, 2.0, nz.z * sg), Vector2(0.0, 0.0), Vector2(lx, 0.0), Vector2(lx, lpan), Vector2(0.0, lpan))
		# dessous de l'avancée seulement (du bord du toit au mur)
		if debord > 0.05:
			var w0 := f0 + nz * lz0 * sg; var w1 := f1 + nz * lz0 * sg
			_quad(Vector3(e0.x, y_e - 0.1, e0.z), Vector3(e1.x, y_e - 0.1, e1.z), Vector3(w1.x, y_egout - 0.1, w1.z), Vector3(w0.x, y_egout - 0.1, w0.z),
				Vector3(-nz.x * sg * 0.2, -2.0, -nz.z * sg * 0.2), Vector2(0.0, 0.0), Vector2(lx, 0.0), Vector2(lx, debord), Vector2(0.0, debord))

## case de la porte sur une façade (même découpage en fenêtres que le shader), -1 : pas de porte
static func case_porte(L: float, pas: float, alea: float) -> int:
	var nw := maxi(1, int(floor(L / pas)))
	if L < 3.0: return -1
	if nw >= 3: return 1 + mini(int(alea * float(nw - 2)), nw - 3)
	return mini(int(alea * float(nw)), nw - 1)

## sol juste devant un mur (à 0,6 m dehors)
func _sol_devant(p: Vector3, dehors: Vector3) -> float:
	var q := p + dehors.normalized() * 0.6
	return WD.h0(q.x, q.z)

## mur et case de la porte : [mur, case, sol devant la porte] ; on garde le mur préféré (la rue)
## tant que la porte n'y flotte pas de plus de fl_max au-dessus du sol, sinon le mur le plus favorable
func _choisir_porte(murs: Array, prefere: int, alea: float, g_haut: float, enf: float, pas: float, fl_max: float) -> Array:
	var meilleur := [-1, -1, 0.0]; var fl_min := 1e9
	for j in 4:
		var w := (prefere + j) % 4
		var m: Array = murs[w]
		var a0: Vector3 = m[0]; var a1: Vector3 = m[1]; var o: Vector3 = m[2]
		var L := (a1 - a0).length()
		var cp0 := case_porte(L, pas, alea)
		if cp0 < 0: continue
		var nw := maxi(1, int(floor(L / pas))); var sp := L / float(nw)
		var k0 := 1 if nw >= 3 else 0
		var k1 := (nw - 2) if nw >= 3 else (nw - 1)
		var ck := cp0; var gk := 0.0; var sc := 1e9
		for k in range(k0, k1 + 1):
			var pk := a0 + (a1 - a0) * ((float(k) + 0.5) * sp / L)
			var gg := _sol_devant(pk, o)
			var s2 := gg + 0.08 * absf(float(k - cp0))
			if s2 < sc:
				sc = s2; ck = k; gk = gg
		var fl := maxf(gk + 0.15, g_haut - enf) - gk
		if w == prefere and fl <= fl_max: return [w, ck, gk]
		if fl < fl_min:
			fl_min = fl; meilleur = [w, ck, gk]
	return meilleur

## porte surélevée d'une maison : un palier devant la porte et des marches de pierre le long du mur
func _marches(m: Array, cp: int, pas: float, g: float, y: float, dw: float) -> void:
	var h := y - g
	if h < 0.3: return
	var a0: Vector3 = m[0]; var a1: Vector3 = m[1]; var o: Vector3 = (m[2] as Vector3).normalized()
	var L := (a1 - a0).length(); var tl := (a1 - a0) / L
	var nw := maxi(1, int(floor(L / pas))); var sp := L / float(nw)
	var u := (float(cp) + 0.5) * sp
	var prof := 1.15
	_style(PIERRE, 0, 0, 0, 1.0, 0.37)
	_boite(a0 + tl * u + o * (prof * 0.5), tl * (dw + 0.25), o * (prof * 0.5), g - 0.6, y - 0.02, g, true)
	_collision_boite(a0 + tl * u + o * (prof * 0.5), tl * (dw + 0.25), o * (prof * 0.5), g - 0.6, y - 0.02)
	var sens := 1.0 if (L - u) > u else -1.0
	var nm := mini(int(ceil(h / 0.24)), 10)
	var hm := h / float(nm)
	var s0 := u + sens * (dw + 0.25)
	var fin := 0
	for j in range(1, nm + 1):
		var top := y - 0.02 - float(j) * hm
		var sj := s0 + sens * (float(j) - 0.5) * 0.3
		if sj < 0.15 or sj > L - 0.15: break
		if top <= _sol_devant(a0 + tl * sj, o) + 0.04: break
		_boite(a0 + tl * sj + o * (prof * 0.5), tl * 0.15, o * (prof * 0.5), g - 0.6, top, g, true)
		fin = j
	if fin > 0:
		var ra := a0 + tl * (s0 - sens * 0.05) + o * (prof * 0.5); var rb := a0 + tl * (s0 + sens * (float(fin) * 0.3 + 0.25)) + o * (prof * 0.5)
		_collision_rampe(Vector3(ra.x, y - 0.02, ra.z), Vector3(rb.x, y - 0.02 - (float(fin) + 1.0) * hm, rb.z), prof)

## un plan incliné invisible par-dessus des marches : on y monte à pied (avant la 3.2, on traversait les escaliers)
func _collision_rampe(a: Vector3, b: Vector3, large: float) -> void:
	var d := b - a; var L := d.length(); var z := d / L
	var x := Vector3.UP.cross(z).normalized(); var y := z.cross(x).normalized()
	var cs := CollisionShape3D.new(); var bx := BoxShape3D.new(); bx.size = Vector3(large, 0.5, L)
	cs.shape = bx; cs.transform = Transform3D(Basis(x, y, z), (a + b) * 0.5 - y * 0.25)
	corps.add_child(cs)

## perron : des marches de face devant un grand portail (p : pied du mur au milieu du portail)
func _perron(p: Vector3, dehors: Vector3, le_long: Vector3, g: float, y: float, w: float) -> void:
	var h := y - g
	if h < 0.3: return
	var on := dehors.normalized(); var tn := le_long.normalized()
	var nm := mini(int(ceil(h / 0.2)), 18)
	var hm := h / float(nm)
	_style(PIERRE, 0, 0, 0, w, 0.41)
	# si la rue descend, les marches continuent jusqu'au sol
	while nm < 44:
		var q := p + on * (float(nm) * 0.36)
		if y - float(nm) * hm <= WD.h0(q.x, q.z) + 0.05: break
		nm += 1
	for j in nm:
		var top := y - 0.02 - float(j) * hm
		_boite(p + on * ((float(j) + 0.5) * 0.36), tn * (w * 0.5 + 0.08 * float(mini(j, 18))), on * 0.18, minf(g, _sol_devant(p + on * (float(j) * 0.36), on)) - 0.6, top, g, true)
	var ra := p + on * 0.3; var rb := p + on * (float(nm) * 0.36 + 0.4)
	_collision_boite(p + on * 0.16, tn * (w * 0.5), on * 0.16, g - 0.6, y - 0.02)
	_collision_rampe(Vector3(ra.x, y - 0.02, ra.z), Vector3(rb.x, y - float(nm) * hm - 0.25, rb.z), w + 0.3)

## toit en croupe (quatre pans) sur un rectangle : ax le long du faîtage (|ax| >= |az|)
func _croupe(c: Vector3, ax: Vector3, az: Vector3, y: float, h: float, couleur: int, graine: float) -> void:
	var la := ax.length(); var lz := az.length()
	var ux := ax / la; var uz := az / lz
	var rr := maxf(la - lz, 0.0)
	var top := y + h
	var r0 := c - ux * rr; var r1 := c + ux * rr
	var q := [c - ax - az, c + ax - az, c + ax + az, c - ax + az]
	var lp := sqrt(lz * lz + h * h)
	_style(TOIT, 1 + _neige, couleur, 0, la * 2.0, graine)
	_quad(Vector3(q[0].x, y, q[0].z), Vector3(q[1].x, y, q[1].z), Vector3(r1.x, top, r1.z), Vector3(r0.x, top, r0.z), -uz + Vector3.UP,
		Vector2(0, 0), Vector2(la * 2.0, 0), Vector2(la + rr, lp), Vector2(la - rr, lp))
	_quad(Vector3(q[2].x, y, q[2].z), Vector3(q[3].x, y, q[3].z), Vector3(r0.x, top, r0.z), Vector3(r1.x, top, r1.z), uz + Vector3.UP,
		Vector2(0, 0), Vector2(la * 2.0, 0), Vector2(la + rr, lp), Vector2(la - rr, lp))
	_tri(Vector3(q[1].x, y, q[1].z), Vector3(q[2].x, y, q[2].z), Vector3(r1.x, top, r1.z), ux + Vector3.UP, Vector2(0, 0), Vector2(lz * 2.0, 0), Vector2(lz, lp))
	_tri(Vector3(q[3].x, y, q[3].z), Vector3(q[0].x, y, q[0].z), Vector3(r0.x, top, r0.z), -ux + Vector3.UP, Vector2(0, 0), Vector2(lz * 2.0, 0), Vector2(lz, lp))

# ---------------------------------------------------------------- une ville
func _ville(d: Dictionary, foret: Node) -> void:
	_neige = 2 if int(d.get("neige", 0)) == 1 else 0
	for b in d.batiments:
		liste.append(b)
		match String(b.type):
			"maison": _maison(b)
			"hotel_de_ville": _hotel_de_ville(b)
			"cathedrale": _cathedrale(b)
			"guilde": _guilde(b)
			"fontaine": _fontaine(b)
			"etal": _etal(b)
			"eglise": _eglise(b)
			"palais": _palais(b)
			"puits": _puits(b)
	for q in d.quais: _quai(q)
	if foret: _arbres(d.arbres, foret)
	_resumer(d)

## pour les sons : le centre et la taille de la ville, ses marchés (étals, places), ses fontaines et ses clochers
func _resumer(d: Dictionary) -> void:
	var cx := float(d.centre[0]); var cz := float(d.centre[1])
	var r := 40.0
	var marches := PackedVector2Array()
	for b in d.batiments:
		var bx := float(b.c[0]); var bz := float(b.c[1])
		r = maxf(r, Vector2(bx - cx, bz - cz).length())
		var t := String(b.type)
		if t == "etal": marches.append(Vector2(bx, bz))
		elif t == "fontaine" or t == "eglise" or t == "cathedrale":
			var m := Marker3D.new()
			m.name = "%s_%s" % [t, String(d.get("id", "v"))]
			var g := WD.h0(bx, bz)
			m.position = Vector3(bx, g + (0.8 if t == "fontaine" else (34.0 if t == "cathedrale" else 18.0)), bz)
			m.add_to_group("fontaines" if t == "fontaine" else "clochers")
			add_child(m)
	for pl in d.get("places", []):
		var c := Vector2.ZERO
		for q in pl: c += Vector2(float(q[0]), float(q[1]))
		if (pl as Array).size() > 0: marches.append(c / float((pl as Array).size()))
	resume.append({"id": String(d.get("id", "")), "cx": cx, "cz": cz, "r": r + 25.0, "marches": marches})

## la ville la plus proche de (x, z) (celle dont on est le plus près du bord)
func ville_proche(x: float, z: float) -> Dictionary:
	var best := {}; var bd := 1e18
	for v in resume:
		var d := Vector2(float(v.cx) - x, float(v.cz) - z).length() - float(v.r)
		if d < bd: bd = d; best = v
	return best if bd < 600.0 else {}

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
	var et := int(b.etages)
	var plat := int(b.get("plat", 0)) == 1
	var face := int(b.face)
	# façade sur rue : quel mur
	var murs := [[c - hx - hz, c + hx - hz, -n], [c + hx - hz, c + hx + hz, t], [c + hx + hz, c - hx + hz, n], [c - hx + hz, c - hx - hz, -t]]
	var face_mur: int = [0, 2, 3, 1][face]
	# la porte au ras de la rue (à la case la plus basse de la façade) ; sur une pente, la maison s'enfonce
	# derrière d'un étage au plus, et quelques marches mènent à la porte ; si la rue est trop en contrebas,
	# la porte passe du côté du haut (la façade sur rue garde alors un haut soubassement de pierre)
	var enf := 2.2 if et <= 1 else (3.0 if et == 2 else 3.6)
	var po: Array = _choisir_porte(murs, face_mur, float(b.get("porte", 0.5)), g.x, enf, 2.6, 2.0)
	var mur_porte: int = po[0]; var cp: int = po[1]; var gp: float = po[2]
	var base := (maxf(gp + 0.15, g.x - enf) if mur_porte >= 0 else g.x + 0.12)
	var bas := g.y - 1.2
	var haut := base + ETAGE_RDC + ETAGE * float(et - 1)
	var graine := float(int(b.graine) % 1000) / 1000.0
	var bits_base := int(b.rdc) + 2 * int(b.colombage) + (8 if plat else 0)
	var couleurs := int(b.crepi) * 8 + int(b.volets)
	for i in 4:
		var m: Array = murs[i]
		var bits := bits_base + (4 if i == face_mur else 0)
		var L := ((m[1] as Vector3) - (m[0] as Vector3)).length()
		var cpi := cp if i == mur_porte else -1
		_style(MUR, bits, couleurs, et + 8 * (cpi + 1), L, graine + 0.1 * i)
		_mur(m[0], m[1], bas, haut + (0.7 if plat else 0.0), base, m[2])
	if mur_porte >= 0:
		_marches(murs[mur_porte], cp, 2.6, gp, base, 0.62)
		var mp: Array = murs[mur_porte]; var vp: Vector3 = (mp[1] as Vector3) - (mp[0] as Vector3)
		_porte(b, (mp[0] as Vector3) + vp * ((float(cp) + 0.5) / float(maxi(1, int(floor(vp.length() / 2.6))))), base, mp[2])
	if plat:
		# terrasse derrière un petit parapet
		_style(TERRASSE, 0, couleurs, 0, 1.0, graine)
		var q := [c - hx - hz, c + hx - hz, c + hx + hz, c - hx + hz]
		var lx := hx.length() * 2.0; var lz := hz.length() * 2.0
		_quad(Vector3(q[0].x, haut + 0.05, q[0].z), Vector3(q[1].x, haut + 0.05, q[1].z), Vector3(q[2].x, haut + 0.05, q[2].z), Vector3(q[3].x, haut + 0.05, q[3].z),
			Vector3.UP, Vector2(0, 0), Vector2(lx, 0), Vector2(lx, lz), Vector2(0, lz))
		_collision_boite(c, hx, hz, bas, haut + 0.7)
		return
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
	# un peu moins d'ardoise : la ville reste rouge et orangée
	var toit := int(b.toit)
	if _magnelia and toit == 3 and int(b.graine) % 2 == 0: toit = 1
	var deb := float(b.get("debord", 0.35))
	_toit(c, rx, rz, haut, hroof, deb, toit, graine, 0.04 if deb < 0.5 else deb * 0.7)
	# cheminée
	if int(b.cheminee) == 1:
		var k := 0.25 + 0.5 * graine
		var cc := c + rx * (k * 2.0 - 1.0) * 0.8 + rz * 0.25
		_style(PIERRE, 0, 0, 0, 0.7, graine)
		_boite(cc, rx.normalized() * 0.32, rz.normalized() * 0.32, haut + hroof * 0.5, haut + hroof + 0.9, base)
		if int(b.graine) % 3 != 0:
			var kc := Vector2i(floori(cc.x / 32.0), floori(cc.z / 32.0))
			if not cheminees.has(kc): cheminees[kc] = []
			cheminees[kc].append(Vector3(cc.x, haut + hroof + 1.0, cc.z))
	_collision_boite(c, hx, hz, bas, haut + hroof * 0.6)

# ---------------------------------------------------------------- hôtel de ville
func _hotel_de_ville(b: Dictionary) -> void:
	var ax: Array = _axes(b)
	var t: Vector3 = ax[0]; var n: Vector3 = ax[1]
	var c := Vector3(float(b.c[0]), 0.0, float(b.c[1]))
	_choisir(c.x, c.z)
	var hx := t * (float(b.l) * 0.5); var hz := n * (float(b.p) * 0.5)
	var g := _sol_rect(c, hx, hz)
	var pf := c - hz
	var gp := _sol_devant(pf, -n)
	var base := maxf(gp + 0.15, g.x - 3.5); var bas := minf(g.y, gp) - 1.5
	_perron(pf, -n, t, gp, base, 3.0)
	_porte(b, pf, base, -n)
	var haut := base + 4.2 * 3.0
	var murs := [[c - hx - hz, c + hx - hz, -n], [c + hx - hz, c + hx + hz, t], [c + hx + hz, c - hx + hz, n], [c - hx + hz, c - hx - hz, -t]]
	for i in 4:
		var m: Array = murs[i]
		var L := ((m[1] as Vector3) - (m[0] as Vector3)).length()
		var cp := (maxi(1, int(floor(L / 3.6))) / 2) if i == 0 else -1
		_style(MUR, 1 + (4 if i == 0 else 0) + 16, 2 * 8 + 3, 3 + 8 * (cp + 1), L, 0.3 + 0.1 * i)
		_mur(m[0], m[1], bas, haut, base, m[2])
	var hroof := hz.length() * 1.0
	for sg: float in [-1.0, 1.0]:
		var e := c + hx * sg
		_style(PIERRE, 0, 0, 0, hz.length() * 2.0, 0.7)
		_tri(Vector3((e - hz).x, haut, (e - hz).z), Vector3((e + hz).x, haut, (e + hz).z), Vector3(e.x, haut + hroof, e.z), hx * sg,
			Vector2(0.0, haut - base), Vector2(hz.length() * 2.0, haut - base), Vector2(hz.length(), haut + hroof - base))
	_toit(c, hx, hz, haut, hroof, 0.5, 3, 0.4, 0.15)
	# beffroi au milieu de la façade (côté place)
	var tc := c - n * (hz.length() - 3.5)
	var tw := 3.4
	_style(PIERRE, 0, 0, 0, tw * 2.0, 0.2)
	_boite(tc, t * tw, n * tw, bas, haut + 12.0, base, false)
	_style(CATH, 2, 0, 0, tw * 2.0, 0.25)
	_boite(tc, t * (tw + 0.03), n * (tw + 0.03), haut + 4.2, haut + 11.6, haut + 4.2, false)
	_fleche(tc, tw + 0.12, haut + 12.0, 14.0, 3, t, n)
	_collision_boite(c, hx, hz, bas, haut + hroof * 0.6)
	_collision_boite(tc, t * tw, n * tw, bas, haut + 12.0)

## flèche (pyramide à 4 pans) posée sur une tour carrée
func _fleche(c: Vector3, r: float, y: float, h: float, couleur: int, t := Vector3(1, 0, 0), n := Vector3(0, 0, 1)) -> void:
	# la flèche suit les axes du bâtiment (sinon elle est de travers sur sa tour)
	var tr := t.normalized() * r; var nr := n.normalized() * r
	var p := [-tr - nr, tr - nr, tr + nr, -tr + nr]
	var top := Vector3(c.x, y + h, c.z)
	_style(TOIT, 1 + _neige, couleur, 0, r * 2.0, 0.5)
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
	var pf := c - hl
	var gp := _sol_devant(pf, -n)
	var base := maxf(gp + 0.2, g.x - 4.0); var bas := minf(g.y, gp) - 2.0
	_perron(pf, -n, t, gp, base, 6.0)
	_porte(b, pf, base, -n)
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
		_style(CATH, 4 if i == 0 else 8, 0, 0, ((m[1] as Vector3) - (m[0] as Vector3)).length(), 0.5 + 0.1 * i)
		_mur(m[0], m[1], bas, y_nef, base, m[2])
	var hroof := 7.0 * 1.5
	for sg: float in [-1.0, 1.0]:
		var e := c + hl * sg
		_style(PIERRE, 0, 0, 0, 14.0, 0.6)
		_tri(Vector3((e - nef).x, y_nef, (e - nef).z), Vector3((e + nef).x, y_nef, (e + nef).z), Vector3(e.x, y_nef + hroof, e.z), hl * sg,
			Vector2(0.0, y_nef - base), Vector2(14.0, y_nef - base), Vector2(7.0, y_nef + hroof - base))
	_toit(c, hl, nef, y_nef, hroof, 0.4, 3, 0.8, 0.0)
	_collision_boite(c, nef, hl, bas, y_nef + hroof * 0.6)
	# deux tours sur la façade, avec leurs flèches
	for sg: float in [-1.0, 1.0]:
		var tc := c - hl + n * 3.4 + t * 9.0 * sg              # les tours avancent de 1,2 m devant la façade
		var r := 4.6
		_style(PIERRE, 0, 0, 0, r * 2.0, 0.3 + sg * 0.1)
		_boite(tc, t * r, n * r, bas, base + 38.0, base, false)
		_style(CATH, 2, 0, 0, r * 2.0, 0.7)
		_boite(tc, t * (r + 0.03), n * (r + 0.03), base + 29.5, base + 37.6, base + 29.5, false)
		_fleche(tc, r + 0.1, base + 38.0, 24.0, 3, t, n)
		_collision_boite(tc, t * r, n * r, bas, base + 38.0)
	# chevet (abside) : demi-octogone au bout de la nef
	var ac := c + hl
	_style(CATH, 1, 0, 0, 5.4, 0.9)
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
		_style(CATH, 1, 0, 0, 5.4, 0.9)
	_collision_boite(ac + n * 3.5, t * 7.0, n * 3.5, bas, base + 19.0)

# ---------------------------------------------------------------- maison de la guilde Drakaina Tail
func _guilde(b: Dictionary) -> void:
	var ax: Array = _axes(b)
	var t: Vector3 = ax[0]; var n: Vector3 = ax[1]
	var c := Vector3(float(b.c[0]), 0.0, float(b.c[1]))
	_choisir(c.x, c.z)
	var hx := t * (float(b.l) * 0.5); var hz := n * (float(b.p) * 0.5)
	var g := _sol_rect(c, hx, hz)
	var pf := c - hz - n * 6.0
	var gp := _sol_devant(pf, -n)
	var base := maxf(gp + 0.15, g.x - 3.5); var bas := minf(g.y, gp) - 2.0
	_perron(pf, -n, t, gp, base, 2.8)
	_porte(b, pf, base, -n)
	var haut := base + 4.0 + 3.6 * 2.0
	# grand corps de bâtiment : rez-de-chaussée de pierre, étages à colombages, façade vers la rivière (-n)
	var murs := [[c - hx - hz, c + hx - hz, -n], [c + hx - hz, c + hx + hz, t], [c + hx + hz, c - hx + hz, n], [c - hx + hz, c - hx - hz, -t]]
	for i in 4:
		var m: Array = murs[i]
		_style(MUR, 1 + 2 + (4 if i == 0 else 0) + 32, 1 * 8 + 1, 3, ((m[1] as Vector3) - (m[0] as Vector3)).length(), 0.2 + 0.1 * i)
		_mur(m[0], m[1], bas, haut, base, m[2])
	var hroof := hz.length() * 1.15
	for sg: float in [-1.0, 1.0]:
		var e := c + hx * sg
		_style(PIGNON, 1 + 2 + 32, 1 * 8 + 1, 3, hz.length() * 2.0, 0.6)
		_tri(Vector3((e - hz).x, haut, (e - hz).z), Vector3((e + hz).x, haut, (e + hz).z), Vector3(e.x, haut + hroof, e.z), hx * sg,
			Vector2(0.0, haut - base), Vector2(hz.length() * 2.0, haut - base), Vector2(hz.length(), haut + hroof - base))
	_toit(c, hx, hz, haut, hroof, 0.6, 0, 0.5, 0.3)
	# avant-corps de l'entrée, avec un pignon sur la façade
	var ec := c - hz - n * 3.0
	var ex := t * 6.0; var ez := n * 3.0
	# avant-corps : sa façade (vers la rivière) porte la grande entrée au milieu
	var pe := [ec - ex - ez, ec + ex - ez, ec + ex + ez, ec - ex + ez]
	for i in 4:
		var a2: Vector3 = pe[i]; var b2: Vector3 = pe[(i + 1) % 4]
		var mid := (a2 + b2) * 0.5 - ec
		var L2 := (b2 - a2).length()
		var cp2 := (maxi(1, int(floor(L2 / 2.6))) / 2) if i == 0 else -1
		_style(MUR, 1 + 2 + 32 + (4 if i == 0 else 0), 1 * 8 + 1, 2 + 8 * (cp2 + 1), L2, 0.9)
		_mur(a2, b2, bas, base + 9.0, base, Vector3(mid.x, 0, mid.z))
	_style(PIGNON, 1 + 2 + 32, 1 * 8 + 1, 2 + 32, 12.0, 0.95)
	_tri(Vector3((ec - ex - ez).x, base + 9.0, (ec - ex - ez).z), Vector3((ec + ex - ez).x, base + 9.0, (ec + ex - ez).z), Vector3((ec - ez).x, base + 15.0, (ec - ez).z),
		-n, Vector2(0, 9.0), Vector2(12.0, 9.0), Vector2(6.0, 15.0))
	_toit(ec, ez, ex, base + 9.0, 6.0, 0.4, 0, 0.7, 0.2)
	_collision_boite(ec, ex, ez, bas, base + 9.0)
	# tour de la guilde (au coin), haute, avec sa flèche et ses bannières
	var tc := c + hx - t * 4.5 - hz + n * 4.5
	var r := 4.2
	_style(PIERRE, 0, 0, 0, r * 2.0, 0.4)
	_boite(tc, t * r, n * r, bas, base + 30.0, base, false)
	_style(CATH, 2, 0, 0, r * 2.0, 0.45)
	_boite(tc, t * (r + 0.03), n * (r + 0.03), base + 22.0, base + 29.6, base + 22.0, false)
	_fleche(tc, r + 0.12, base + 30.0, 13.0, 0, t, n)
	_collision_boite(tc, t * r, n * r, bas, base + 30.0)
	# bannières de la guilde sur la façade (rouge et or, l'emblème au milieu)
	for k: float in [-1.0, 1.0]:
		var bc := c - hz - n * 0.12 + t * (hx.length() * 0.55 * k)
		_style(TOILE, 8, int(b.get("banniere", 0)), 0, 2.6, 0.5)
		_quad(Vector3((bc - t * 1.3).x, base + 4.5, (bc - t * 1.3).z), Vector3((bc + t * 1.3).x, base + 4.5, (bc + t * 1.3).z),
			Vector3((bc + t * 1.3).x, haut - 0.6, (bc + t * 1.3).z), Vector3((bc - t * 1.3).x, haut - 0.6, (bc - t * 1.3).z), -n,
			Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1))
	_collision_boite(c, hx, hz, bas, haut + hroof * 0.6)

# ---------------------------------------------------------------- église (ou chapelle)
func _eglise(b: Dictionary) -> void:
	var ax: Array = _axes(b)
	var t: Vector3 = ax[0]; var n: Vector3 = ax[1]
	var c := Vector3(float(b.c[0]), 0.0, float(b.c[1]))
	_choisir(c.x, c.z)
	var grande := int(b.get("grande", 1)) == 1
	var W := float(b.l); var Lg := float(b.p)
	var hw := t * (W * 0.5)
	var tour := 7.0 if grande else 4.0
	var lnef := Lg - tour + 0.3
	var cn := c + n * ((tour - 0.3) * 0.5)               # nef derrière le clocher (façade et clocher du côté -n, vers la place)
	var hl := n * (lnef * 0.5)
	var g := _sol_rect(c, hw, n * (Lg * 0.5))
	var pf := c - n * (Lg * 0.5)
	var gp := _sol_devant(pf, -n)
	var base := maxf(gp + 0.2, g.x - 3.5); var bas := minf(g.y, gp) - 1.8
	_perron(pf, -n, t, gp, base, 3.2 if grande else 2.4)
	_porte(b, pf, base, -n)
	var hmur := 12.0 if grande else 9.8
	var murs := [[cn - hw - hl, cn + hw - hl, -n], [cn + hw - hl, cn + hw + hl, t], [cn + hw + hl, cn - hw + hl, n], [cn - hw + hl, cn - hw - hl, -t]]
	for i in 4:
		var m: Array = murs[i]
		_style(CATH, 1, 0, 0, ((m[1] as Vector3) - (m[0] as Vector3)).length(), 0.3 + 0.1 * i)
		_mur(m[0], m[1], bas, base + hmur, base, m[2])
	var hroof := W * 0.5 * 1.25
	for sg: float in [-1.0, 1.0]:
		var e := cn + hl * sg
		_style(PIERRE, 0, 0, 0, W, 0.6)
		_tri(Vector3((e - hw).x, base + hmur, (e - hw).z), Vector3((e + hw).x, base + hmur, (e + hw).z), Vector3(e.x, base + hmur + hroof, e.z), hl * sg,
			Vector2(0.0, hmur), Vector2(W, hmur), Vector2(W * 0.5, hmur + hroof))
	_toit(cn, hl, hw, base + hmur, hroof, 0.35, 3 if grande else 2, 0.6, 0.05)
	_collision_boite(cn, hw, hl, bas, base + hmur + hroof * 0.5)
	# clocher-porche : le portail et la rosace sur sa face avant, l'étage des cloches en haut, la flèche
	var r := tour * 0.5
	var tc := c - n * (Lg * 0.5 - r)
	var htour := 28.0 if grande else 15.0
	var pt := [tc - t * r - n * r, tc + t * r - n * r, tc + t * r + n * r, tc - t * r + n * r]
	for i in 4:
		var a2: Vector3 = pt[i]; var b2: Vector3 = pt[(i + 1) % 4]
		var mid := (a2 + b2) * 0.5 - tc
		if i == 0: _style(CATH, 4 + (32 if grande else 16), 0, 0, (b2 - a2).length(), 0.7)
		else: _style(PIERRE, 0, 0, 0, (b2 - a2).length(), 0.7 + 0.05 * i)
		_mur(a2, b2, bas, base + htour, base, Vector3(mid.x, 0, mid.z))
	_style(CATH, 2, 0, 0, r * 2.0, 0.75)
	_boite(tc, t * (r + 0.03), n * (r + 0.03), base + htour - 7.4, base + htour - 0.2, base + htour - 7.4, false)
	_fleche(tc, r + 0.1, base + htour, 14.0 if grande else 8.0, 3 if grande else 2, t, n)
	_collision_boite(tc, t * r, n * r, bas, base + htour)
	# chevet (grande église) : demi-octogone
	if grande:
		var ac := cn + hl
		var pts := []
		for k in 5:
			var an := PI * float(k) / 4.0
			pts.append(ac + t * (cos(an) * W * 0.5) + n * (sin(an) * W * 0.5))
		for k in 4:
			var a2: Vector3 = pts[k]; var b2: Vector3 = pts[k + 1]
			var mid := (a2 + b2) * 0.5 - ac
			var Lk := (b2 - a2).length()
			_style(CATH, 1, 0, 0, Lk, 0.9)
			_mur(a2, b2, bas, base + hmur - 1.0, base, mid)
			_style(TOIT, 1, 3, 0, Lk, 0.9)
			_tri(Vector3(a2.x, base + hmur - 1.0, a2.z), Vector3(b2.x, base + hmur - 1.0, b2.z), Vector3(ac.x, base + hmur + 4.0, ac.z), Vector3(mid.x, 1.5, mid.z),
				Vector2(0, 0), Vector2(Lk, 0), Vector2(Lk * 0.5, 5.5))
		_collision_boite(ac + n * (W * 0.25), hw, n * (W * 0.25), bas, base + hmur)

# ---------------------------------------------------------------- palais (Crocéa)
func _palais(b: Dictionary) -> void:
	var ax: Array = _axes(b)
	var t: Vector3 = ax[0]; var n: Vector3 = ax[1]
	var c := Vector3(float(b.c[0]), 0.0, float(b.c[1]))
	_choisir(c.x, c.z)
	var hx := t * (float(b.l) * 0.5); var hz := n * (float(b.p) * 0.5)
	var g := _sol_rect(c, hx, hz)
	var pf := c - hz - n * 8.0
	var gp := _sol_devant(pf, -n)
	var base := maxf(gp + 0.2, g.x - 4.0); var bas := minf(g.y, gp) - 2.5
	_perron(pf, -n, t, gp, base, 4.0)
	_porte(b, pf, base, -n)
	var haut := base + 4.2 * 4.0
	var murs := [[c - hx - hz, c + hx - hz, -n], [c + hx - hz, c + hx + hz, t], [c + hx + hz, c - hx + hz, n], [c - hx + hz, c - hx - hz, -t]]
	for i in 4:
		var m: Array = murs[i]
		var L := ((m[1] as Vector3) - (m[0] as Vector3)).length()
		var cp := (maxi(1, int(floor(L / 3.6))) / 2) if i == 0 else -1
		_style(MUR, 1 + 16 + (4 if i == 0 else 0), 7 * 8 + 1, 4 + 8 * (cp + 1), L, 0.2 + 0.1 * i)
		_mur(m[0], m[1], bas, haut, base, m[2])
	var hroof := hz.length() * 0.8
	for sg: float in [-1.0, 1.0]:
		var e := c + hx * sg
		_style(PIERRE, 0, 0, 0, hz.length() * 2.0, 0.6)
		_tri(Vector3((e - hz).x, haut, (e - hz).z), Vector3((e + hz).x, haut, (e + hz).z), Vector3(e.x, haut + hroof, e.z), hx * sg,
			Vector2(0.0, haut - base), Vector2(hz.length() * 2.0, haut - base), Vector2(hz.length(), haut + hroof - base))
	_toit(c, hx, hz, haut, hroof, 0.5, 5, 0.3, 0.2)
	_collision_boite(c, hx, hz, bas, haut + hroof * 0.6)
	# quatre tours d'angle et un pavillon d'entrée
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			var tc := c + hx * sx + hz * sz
			var r := 5.5
			_style(PIERRE, 0, 0, 0, r * 2.0, 0.3)
			_boite(tc, t * r, n * r, bas, haut + 9.0, base, false)
			_style(CATH, 2, 0, 0, r * 2.0, 0.35)
			_boite(tc, t * (r + 0.03), n * (r + 0.03), haut + 1.2, haut + 8.6, haut + 1.2, false)
			_fleche(tc, r + 0.1, haut + 9.0, 14.0, 5, t, n)
			_collision_boite(tc, t * r, n * r, bas, haut + 9.0)
	var ec := c - hz - n * 4.0
	var ex := t * 9.0; var ez := n * 4.0
	var pe := [ec - ex - ez, ec + ex - ez, ec + ex + ez, ec - ex + ez]
	for i in 4:
		var a2: Vector3 = pe[i]; var b2: Vector3 = pe[(i + 1) % 4]
		var mid := (a2 + b2) * 0.5 - ec
		var L2 := (b2 - a2).length()
		var cp2 := (maxi(1, int(floor(L2 / 3.6))) / 2) if i == 0 else -1
		_style(MUR, 1 + 16 + (4 if i == 0 else 0), 7 * 8 + 1, 3 + 8 * (cp2 + 1), L2, 0.9)
		_mur(a2, b2, bas, base + 14.0, base, Vector3(mid.x, 0, mid.z))
	_croupe(ec, ex + t * 0.3, ez + n * 0.3, base + 14.0, 4.5, 5, 0.8)
	_collision_boite(ec, ex, ez, bas, base + 14.0)

# ---------------------------------------------------------------- puits (place des villages)
func _puits(b: Dictionary) -> void:
	var c := Vector3(float(b.c[0]), 0.0, float(b.c[1]))
	_choisir(c.x, c.z)
	var y := WD.h0(c.x, c.z)
	var R := 1.1
	_style(PIERRE, 0, 0, 0, 1.0, 0.2)
	for k in 12:
		var a0 := TAU * k / 12.0; var a1 := TAU * (k + 1) / 12.0
		var o0 := Vector3(cos(a0), 0, sin(a0)); var o1 := Vector3(cos(a1), 0, sin(a1))
		_mur(c + o0 * R, c + o1 * R, y - 0.4, y + 0.85, y, o0 + o1)
		_quad(Vector3((c + o0 * R).x, y + 0.85, (c + o0 * R).z), Vector3((c + o1 * R).x, y + 0.85, (c + o1 * R).z),
			Vector3((c + o1 * (R - 0.3)).x, y + 0.85, (c + o1 * (R - 0.3)).z), Vector3((c + o0 * (R - 0.3)).x, y + 0.85, (c + o0 * (R - 0.3)).z),
			Vector3.UP, Vector2(0, 0), Vector2(0.6, 0), Vector2(0.6, 0.3), Vector2(0, 0.3))
	_style(BOIS, 0, 0, 0, 1.0, 0.4)
	for sg: float in [-1.0, 1.0]:
		_boite(c + Vector3(R - 0.15, 0, 0) * sg, Vector3(0.08, 0, 0), Vector3(0, 0, 0.08), y, y + 2.4, y)
	_style(TOIT, 0, 2, 0, 2.0, 0.5)
	_toit(c + Vector3(0, 0, 0), Vector3(R + 0.2, 0, 0), Vector3(0, 0, 0.8), y + 2.3, 0.6, 0.1, 2, 0.5, 0.1)
	var cs := CollisionShape3D.new(); var cy := CylinderShape3D.new(); cy.radius = R; cy.height = 2.0
	cs.shape = cy; cs.position = Vector3(c.x, y, c.z); corps.add_child(cs)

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
		_choisir(x, z)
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
