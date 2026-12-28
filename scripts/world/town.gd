class_name Town
## Magnélia : maisons détaillées, quais, ponts, place, guilde, cathédrale, lampadaires.

const FH := 3.1        # hauteur d'étage
const GFH := 3.5       # rez-de-chaussée
var mats := {}
var g: Gen
var rng := RandomNumberGenerator.new()
var lamp_nodes := []   # positions des lanternes (pour les lumières de nuit)
var root: Node3D
var bodies: StaticBody3D

const PLASTER := [Color(0.96, 0.91, 0.79), Color(0.93, 0.79, 0.55), Color(0.94, 0.72, 0.62), Color(0.97, 0.91, 0.64),
	Color(0.97, 0.96, 0.93), Color(0.8, 0.86, 0.9), Color(0.83, 0.89, 0.76), Color(0.95, 0.8, 0.79), Color(0.9, 0.84, 0.74)]
const ROOFS := [Color(0.78, 0.36, 0.23), Color(0.66, 0.27, 0.19), Color(0.84, 0.46, 0.28), Color(0.42, 0.45, 0.52), Color(0.55, 0.3, 0.22), Color(0.72, 0.4, 0.3)]
const SHUT := [Color(0.27, 0.47, 0.33), Color(0.26, 0.41, 0.62), Color(0.62, 0.22, 0.19), Color(0.78, 0.58, 0.28), Color(0.45, 0.52, 0.56), Color(0.35, 0.28, 0.42)]
const TIMBER := [Color(0.42, 0.3, 0.22), Color(0.5, 0.24, 0.2), Color(0.36, 0.3, 0.27)]

func _tex(n: String) -> Texture2D:
	return load("res://assets/tex/%s.png" % n)

func _std(alb: String, nrm: String, orm: String, vcol: bool, rough := 0.85) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	if alb != "": m.albedo_texture = _tex(alb)
	if nrm != "":
		m.normal_enabled = true; m.normal_texture = _tex(nrm); m.normal_scale = 1.0
	if orm != "":
		m.roughness_texture = _tex(orm); m.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GREEN
		m.ao_enabled = true; m.ao_texture = _tex(orm); m.ao_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_RED
		m.roughness = 1.0
	else:
		m.roughness = rough
	m.vertex_color_use_as_albedo = vcol
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	m.diffuse_mode = BaseMaterial3D.DIFFUSE_BURLEY
	return m

func make_mats():
	mats["plaster"] = _std("plaster_alb", "plaster_nrm", "", true, 0.92)
	mats["stone"] = _std("ashlar_alb", "ashlar_nrm", "ashlar_orm", true)
	mats["wood"] = _std("wood_alb", "wood_nrm", "wood_orm", true)
	mats["paint"] = _std("plaster_alb", "wood_nrm", "", true, 0.7)
	mats["roof"] = _std("roof_alb", "roof_nrm", "roof_orm", true)
	mats["cobble"] = _std("cobble_alb", "cobble_nrm", "cobble_orm", true)
	var gl := ShaderMaterial.new(); gl.shader = load("res://shaders/glass.gdshader"); mats["glass"] = gl
	var me := StandardMaterial3D.new(); me.albedo_color = Color(0.09, 0.09, 0.1); me.metallic = 0.75; me.roughness = 0.42; me.vertex_color_use_as_albedo = true
	mats["metal"] = me
	var cl := StandardMaterial3D.new(); cl.vertex_color_use_as_albedo = true; cl.roughness = 0.95; cl.cull_mode = BaseMaterial3D.CULL_DISABLED
	mats["cloth"] = cl
	var fl := StandardMaterial3D.new(); fl.vertex_color_use_as_albedo = true; fl.roughness = 0.8
	mats["flower"] = fl
	var lg := ShaderMaterial.new(); lg.shader = load("res://shaders/lamp.gdshader"); mats["lamp"] = lg

func kit() -> Kit:
	return Kit.new({"plaster": 3.0, "stone": 2.6, "wood": 1.8, "paint": 1.5, "roof": 2.4, "cobble": 3.4, "glass": 1.0, "metal": 1.0, "cloth": 1.0, "flower": 1.0, "lamp": 1.0})

func build(world: Node3D, gen: Gen):
	g = gen
	rng.seed = Gen.SEED + 99
	make_mats()
	root = Node3D.new(); root.name = "Magnelia"; world.add_child(root)
	bodies = StaticBody3D.new(); bodies.name = "Murs"; root.add_child(bodies)
	# maisons regroupées par quartier (96 m) pour limiter les appels de rendu
	var cells := {}
	for hs in g.houses:
		var key := Vector2i(floori(hs.pos.x / 96.0), floori(hs.pos.y / 96.0))
		if not cells.has(key): cells[key] = kit()
		house(cells[key], hs)
	for key in cells:
		(cells[key] as Kit).commit_to(root, mats, "quartier_%d_%d" % [key.x, key.y])
	var k := kit()
	quays(k)
	k.commit_to(root, mats, "quais")
	for br in g.bridges:
		var kb := kit()
		bridge(kb, br)
		kb.commit_to(root, mats, "pont_" + br.kind)
	var kl := kit()
	guild_hall(kl)
	kl.commit_to(root, mats, "guilde")
	var kc := kit()
	cathedral(kc)
	kc.commit_to(root, mats, "cathedrale")
	var kp := kit()
	plaza_props(kp)
	for lp in g.lamps: lamp(kp, lp)
	kp.commit_to(root, mats, "mobilier")

## ---------- outils de repère local ----------
class Frame:
	var o: Vector3
	var b: Basis
	func _init(origin: Vector3, rot: float):
		o = origin; b = Basis(Vector3.UP, rot)
	func p(x: float, y: float, z: float) -> Vector3:
		return o + b * Vector3(x, y, z)

func _box(k: Kit, f: Frame, mat: String, c: Vector3, he: Vector3, col := Color.WHITE, faces := 63, local_rot := Basis.IDENTITY):
	k.box(mat, f.p(c.x, c.y, c.z), he, f.b * local_rot, col, faces)

func _add_collider(center: Vector3, he: Vector3, rot: float):
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new(); bs.size = he * 2.0
	cs.shape = bs
	cs.transform = Transform3D(Basis(Vector3.UP, rot), center)
	bodies.add_child(cs)

## ---------- maison ----------
func house(k: Kit, hs: Dictionary):
	var r := RandomNumberGenerator.new(); r.seed = hs.seed
	var w: float = hs.size.x; var d: float = hs.size.y
	var rot: float = hs.rot
	var c2: Vector2 = hs.pos
	var fl: int = hs.floors
	var style: int = hs.style
	var bx := Basis(Vector3.UP, rot)
	var lo := 1e9; var hi := -1e9
	for sx in [-0.5, 0.5]:
		for sz in [-0.5, 0.5]:
			var q: Vector3 = Vector3(c2.x, 0, c2.y) + bx * Vector3(w * sx, 0, d * sz)
			var hh := g.h(q.x, q.z)
			lo = minf(lo, hh); hi = maxf(hi, hh)
	var yb := hi + 0.12
	var f := Frame.new(Vector3(c2.x, yb, c2.y), rot)
	var wall_c: Color = PLASTER[r.randi() % PLASTER.size()]
	var roof_c: Color = ROOFS[r.randi() % ROOFS.size()]
	roof_c = roof_c.lightened(r.randf_range(-0.06, 0.08))
	var shut_c: Color = SHUT[r.randi() % SHUT.size()]
	var tim_c: Color = TIMBER[r.randi() % TIMBER.size()]
	var has_shut := r.randf() < 0.6
	var has_boxes := r.randf() < 0.45
	var H := GFH + FH * (fl - 1)
	var plinth := 0.55
	# soubassement en pierre
	_box(k, f, "stone", Vector3(0, (lo - yb - 0.2 + plinth) * 0.5, 0), Vector3(w * 0.5 + 0.06, (plinth - (lo - yb - 0.2)) * 0.5, d * 0.5 + 0.06), Color(0.95, 0.93, 0.9), 15)
	_box(k, f, "stone", Vector3(0, plinth + 0.04, 0), Vector3(w * 0.5 + 0.1, 0.05, d * 0.5 + 0.1), Color(0.9, 0.88, 0.84), 31)
	# murs
	var ground_stone := style == 2
	var wall_bot := plinth
	if ground_stone:
		_box(k, f, "stone", Vector3(0, (plinth + GFH) * 0.5, 0), Vector3(w * 0.5, (GFH - plinth) * 0.5, d * 0.5), Color(0.98, 0.95, 0.9), 15)
		wall_bot = GFH
	_box(k, f, "plaster", Vector3(0, (wall_bot + H) * 0.5, 0), Vector3(w * 0.5, (H - wall_bot) * 0.5, d * 0.5), wall_c, 15)
	# bandeaux entre étages
	for e in range(1, fl):
		var y := GFH + FH * (e - 1)
		var band_mat := "wood" if style == 1 else "stone"
		var bc := tim_c if style == 1 else Color(0.92, 0.9, 0.86)
		_box(k, f, band_mat, Vector3(0, y, 0), Vector3(w * 0.5 + 0.06, 0.09, d * 0.5 + 0.06), bc, 63)
	# chaînages d'angle
	if style == 0 or style == 2 or style == 3:
		var yq := wall_bot + 0.2
		var alt := false
		while yq < H - 0.3:
			for sx in [-1, 1]:
				for sz in [-1, 1]:
					var lx := 0.35 if alt else 0.22
					_box(k, f, "stone", Vector3(sx * (w * 0.5 - lx + 0.03), yq, sz * (d * 0.5 + 0.03)), Vector3(lx, 0.17, 0.03), Color(0.93, 0.9, 0.85), 63)
					_box(k, f, "stone", Vector3(sx * (w * 0.5 + 0.03), yq, sz * (d * 0.5 - (0.22 if alt else 0.35) + 0.03)), Vector3(0.03, 0.17, 0.22 if alt else 0.35), Color(0.93, 0.9, 0.85), 63)
			alt = not alt
			yq += 0.38
	# colombages
	if style == 1:
		_timber(k, f, w, d, fl, tim_c)
	# fenêtres et porte sur les 4 façades
	var faces := [[Vector3(0, 0, 1), w, d * 0.5], [Vector3(0, 0, -1), w, d * 0.5], [Vector3(1, 0, 0), d, w * 0.5], [Vector3(-1, 0, 0), d, w * 0.5]]
	for fi in faces.size():
		var fn: Vector3 = faces[fi][0]; var flen: float = faces[fi][1]; var fdist: float = faces[fi][2]
		var tang := Vector3(fn.z, 0, -fn.x)  # le long de la façade
		var n := maxi(1, int((flen - 1.4) / 2.5))
		if fi >= 2 and flen < 8.0: n = maxi(1, n - 1)
		var door_i := -1
		if fi == 0: door_i = r.randi() % n if n > 1 else 0
		for e in fl:
			var ybase := 0.0 if e == 0 else GFH + FH * (e - 1)
			for i in n:
				var t := (float(i) + 0.5) / n - 0.5
				var lx := t * (flen - 1.2)
				if e == 0 and fi == 0 and i == door_i:
					_door(k, f, fn, tang, fdist, lx, shut_c, r)
					continue
				if e == 0 and fi >= 1 and r.randf() < 0.35: continue
				var ww := 1.05; var wh := 1.45; var sill := ybase + (1.0 if e > 0 else 1.05)
				if e == fl - 1 and fl >= 3: wh = 1.25
				var shop = e == 0 and fi == 0 and hs.get("shop", false)
				_window(k, f, fn, tang, fdist, lx, sill, ww, wh, has_shut and e > 0, shut_c, has_boxes and e > 0 and r.randf() < 0.7, r, style == 1, tim_c)
	# toit
	var ridge_x := w >= d
	var span := d if ridge_x else w
	var length := w if ridge_x else d
	var pitch := r.randf_range(0.85, 1.15)
	var rise := span * 0.5 * pitch
	_roof(k, f, H, span, length, rise, ridge_x, roof_c, wall_c, style == 1, tim_c)
	# lucarnes
	if fl >= 3 and length > 8.5 and r.randf() < 0.6:
		var nd := 1 + int(length > 11.0)
		for i in nd:
			var t := (float(i) + 0.5) / nd - 0.5
			_dormer(k, f, H, span, rise, ridge_x, t * (length - 3.5), roof_c, wall_c, r)
	# cheminées
	var nch := 1 + int(r.randf() < 0.4)
	for i in nch:
		var t := r.randf_range(-0.35, 0.35) * length
		var off := r.randf_range(0.15, 0.3) * span
		var cp := Vector3(t, 0, off) if ridge_x else Vector3(off, 0, t)
		var top := H + rise * (1.0 - off / (span * 0.5)) + 1.1
		_box(k, f, "stone", Vector3(cp.x, (H + top) * 0.5, cp.z), Vector3(0.38, (top - H) * 0.5, 0.3), Color(0.82, 0.76, 0.7), 47)
		_box(k, f, "stone", Vector3(cp.x, top + 0.06, cp.z), Vector3(0.46, 0.07, 0.38), Color(0.7, 0.66, 0.62), 63)
	# balcon
	if style == 3 and fl >= 3:
		var by := GFH + 0.02
		_box(k, f, "stone", Vector3(0, by, d * 0.5 + 0.45), Vector3(minf(2.2, w * 0.3), 0.08, 0.45), Color(0.9, 0.88, 0.84))
		for i in 13:
			var x := -minf(2.2, w * 0.3) + i * minf(2.2, w * 0.3) * 2.0 / 12.0
			_box(k, f, "metal", Vector3(x, by + 0.5, d * 0.5 + 0.86), Vector3(0.015, 0.45, 0.015), Color.WHITE)
		_box(k, f, "metal", Vector3(0, by + 0.95, d * 0.5 + 0.86), Vector3(minf(2.2, w * 0.3), 0.03, 0.03), Color.WHITE)
	_add_collider(Vector3(c2.x, (lo + yb + H) * 0.5, c2.y), Vector3(w * 0.5 + 0.05, (yb + H - lo) * 0.5, d * 0.5 + 0.05), rot)

func _timber(k: Kit, f: Frame, w: float, d: float, fl: int, col: Color):
	var H := GFH + FH * (fl - 1)
	for fn in [Vector3(0, 0, 1), Vector3(0, 0, -1), Vector3(1, 0, 0), Vector3(-1, 0, 0)]:
		var tang := Vector3(fn.z, 0, -fn.x)
		var flen := w if absf(fn.z) > 0.5 else d
		var fd := (d if absf(fn.z) > 0.5 else w) * 0.5 + 0.04
		for e in range(1, fl):
			var y0 := GFH + FH * (e - 1); var y1 := y0 + FH
			# poteaux
			var np := maxi(2, int(flen / 1.25) + 1)
			for i in np:
				var x := -flen * 0.5 + 0.1 + (flen - 0.2) * i / (np - 1)
				var cc = fn * fd + tang * x + Vector3(0, (y0 + y1) * 0.5, 0)
				_box(k, f, "wood", cc, Vector3(0.09, FH * 0.5, 0.09) if absf(fn.z) > 0.5 else Vector3(0.09, FH * 0.5, 0.09), col, 63)
			# sablière
			var ct = fn * fd + Vector3(0, y1 - 0.08, 0)
			_box(k, f, "wood", ct, Vector3(flen * 0.5 if absf(fn.z) > 0.5 else 0.08, 0.08, 0.08 if absf(fn.z) > 0.5 else flen * 0.5), col, 63)
			# croix de Saint-André dans les angles
			for sx in [-1, 1]:
				var x0: float = sx * (flen * 0.5 - 0.75)
				var cc2 = fn * fd + tang * x0 + Vector3(0, (y0 + y1) * 0.5, 0)
				var ang := atan2(FH, 1.25)
				var Lb := sqrt(FH * FH + 1.25 * 1.25) * 0.5
				var rb := Basis(fn, ang * sx)
				var he := Vector3(0.07, Lb, 0.06)
				k.box("wood", f.p(cc2.x, cc2.y, cc2.z), he, f.b * rb, col, 63)

func _window(k: Kit, f: Frame, fn: Vector3, tang: Vector3, fdist: float, lx: float, sill: float, ww: float, wh: float, shutters: bool, sc: Color, fbox: bool, r: RandomNumberGenerator, timber: bool, tc: Color):
	var c := fn * (fdist + 0.005) + tang * lx + Vector3(0, sill + wh * 0.5, 0)
	var lit := 1.0 if r.randf() < 0.45 else 0.0
	# vitre (légèrement en retrait dans l'encadrement)
	var a := f.p(c.x, c.y, c.z) - (f.b * tang) * ww * 0.5 - Vector3(0, wh * 0.5, 0)
	var t3 := f.b * tang
	k.quad("glass", a, a + t3 * ww, a + t3 * ww + Vector3(0, wh, 0), a + Vector3(0, wh, 0), Color(lit, 0, 0), Vector2.ZERO, Vector2(1, 1))
	# encadrement
	var fm := "wood" if timber else "stone"
	var fc := tc if timber else Color(0.94, 0.92, 0.88)
	var out := fn * 0.07
	var he_side := Vector3(0.07, wh * 0.5 + 0.07, 0.07)
	for sx in [-1, 1]:
		var cc = c + tang * (sx * (ww * 0.5 + 0.06)) + out * 0.5
		_box(k, f, fm, cc, _orient(he_side, fn), fc)
	_box(k, f, fm, c + Vector3(0, wh * 0.5 + 0.06, 0) + out * 0.5, _orient(Vector3(ww * 0.5 + 0.13, 0.07, 0.07), fn), fc)
	# appui
	_box(k, f, "stone", c - Vector3(0, wh * 0.5 + 0.05, 0) + fn * 0.09, _orient(Vector3(ww * 0.5 + 0.16, 0.05, 0.11), fn), Color(0.9, 0.88, 0.84))
	# croisillons
	_box(k, f, "paint", c + fn * 0.02, _orient(Vector3(0.025, wh * 0.5, 0.02), fn), Color(0.95, 0.94, 0.9))
	_box(k, f, "paint", c + fn * 0.02 + Vector3(0, wh * 0.12, 0), _orient(Vector3(ww * 0.5, 0.025, 0.02), fn), Color(0.95, 0.94, 0.9))
	# volets
	if shutters:
		for sx in [-1, 1]:
			var open_ang := r.randf_range(0.0, 0.25)
			var cc = c + tang * (sx * (ww * 0.5 + 0.13 + 0.27)) + fn * 0.06
			_box(k, f, "paint", cc, _orient(Vector3(0.27, wh * 0.5 + 0.02, 0.025), fn), sc)
			# lames horizontales
			for i in 6:
				_box(k, f, "paint", cc + fn * 0.03 + Vector3(0, -wh * 0.4 + i * wh * 0.16, 0), _orient(Vector3(0.24, 0.018, 0.012), fn), sc.darkened(0.15))
	# jardinière
	if fbox:
		var bc := c - Vector3(0, wh * 0.5 + 0.2, 0) + fn * 0.22
		_box(k, f, "wood", bc, _orient(Vector3(ww * 0.5 + 0.05, 0.11, 0.12), fn), Color(0.55, 0.38, 0.25))
		var fcols := [Color(0.85, 0.12, 0.18), Color(0.95, 0.45, 0.65), Color(0.98, 0.82, 0.2), Color(0.95, 0.95, 0.98), Color(0.6, 0.3, 0.8)]
		var fcol: Color = fcols[r.randi() % fcols.size()]
		for i in 9:
			var x := -ww * 0.45 + ww * 0.9 * i / 8.0
			var leaf := bc + tang * x + Vector3(0, 0.16 + r.randf() * 0.06, r.randf_range(-0.05, 0.05))
			_box(k, f, "flower", leaf, Vector3(0.07, 0.07, 0.07), Color(0.2, 0.42, 0.16))
			if i % 2 == 0: _box(k, f, "flower", leaf + Vector3(0, 0.08, 0) + fn * 0.04, Vector3(0.05, 0.05, 0.05), fcol)

func _orient(he: Vector3, fn: Vector3) -> Vector3:
	# demi-tailles exprimées (largeur, hauteur, épaisseur) -> axes locaux du bâtiment
	if absf(fn.z) > 0.5: return he
	return Vector3(he.z, he.y, he.x)

func _door(k: Kit, f: Frame, fn: Vector3, tang: Vector3, fdist: float, lx: float, col: Color, r: RandomNumberGenerator):
	var dw := 1.25; var dh := 2.35
	var c := fn * (fdist + 0.03) + tang * lx + Vector3(0, 0.55 + dh * 0.5, 0)
	var dc: Color = [Color(0.5, 0.33, 0.2), Color(0.35, 0.22, 0.15), col.darkened(0.1)][r.randi() % 3]
	_box(k, f, "wood", c, _orient(Vector3(dw * 0.5, dh * 0.5, 0.04), fn), dc)
	# planches et ferrures
	for i in 2:
		_box(k, f, "metal", c + fn * 0.05 + Vector3(0, -dh * 0.25 + i * dh * 0.5, 0), _orient(Vector3(dw * 0.45, 0.03, 0.01), fn), Color.WHITE)
	_box(k, f, "metal", c + fn * 0.06 + tang * (dw * 0.3), _orient(Vector3(0.03, 0.06, 0.03), fn), Color(0.7, 0.6, 0.3))
	# encadrement en pierre + linteau
	for sx in [-1, 1]:
		_box(k, f, "stone", c + tang * (sx * (dw * 0.5 + 0.12)) + fn * 0.04, _orient(Vector3(0.12, dh * 0.5 + 0.1, 0.08), fn), Color(0.92, 0.9, 0.86))
	_box(k, f, "stone", c + Vector3(0, dh * 0.5 + 0.18, 0) + fn * 0.05, _orient(Vector3(dw * 0.5 + 0.28, 0.14, 0.1), fn), Color(0.92, 0.9, 0.86))
	# marche
	_box(k, f, "stone", c - Vector3(0, dh * 0.5 + 0.08, 0) + fn * 0.35, _orient(Vector3(dw * 0.5 + 0.3, 0.12, 0.35), fn), Color(0.86, 0.84, 0.8))
	# lanterne murale
	_box(k, f, "metal", c + tang * (dw * 0.5 + 0.55) + Vector3(0, 0.45, 0) + fn * 0.12, Vector3(0.09, 0.14, 0.09), Color.WHITE)
	_box(k, f, "lamp", c + tang * (dw * 0.5 + 0.55) + Vector3(0, 0.45, 0) + fn * 0.12, Vector3(0.07, 0.1, 0.07), Color.WHITE)

func _roof(k: Kit, f: Frame, H: float, span: float, length: float, rise: float, ridge_x: bool, rc: Color, wc: Color, timber: bool, tc: Color):
	var ov := 0.45; var og := 0.35; var th := 0.14
	var half := span * 0.5 + ov
	var L := length * 0.5 + og
	var drop := ov * (rise / (span * 0.5))
	# coordonnées locales : a = axe du faîtage, b = travers
	var P := func(a: float, b: float, y: float) -> Vector3:
		return f.p(a, y, b) if ridge_x else f.p(b, y, a)
	var ytop := H + rise
	for sgn in [-1.0, 1.0]:
		var e0: Vector3 = P.call(-L, sgn * half, H - drop)
		var e1: Vector3 = P.call(L, sgn * half, H - drop)
		var r0: Vector3 = P.call(-L, 0.0, ytop)
		var r1: Vector3 = P.call(L, 0.0, ytop)
		var slope_len := e0.distance_to(r0)
		var up := Vector3(0, th, 0)
		# face supérieure (tuiles)
		if sgn > 0:
			k.quad("roof", e1 + up, e0 + up, r0 + up, r1 + up, rc, Vector2.ZERO, Vector2(L * 2.0, slope_len))
			k.quad("wood", e0, e1, r1, r0, Color(0.55, 0.42, 0.32), Vector2.ZERO, Vector2(L * 2.0, slope_len))
		else:
			k.quad("roof", e0 + up, e1 + up, r1 + up, r0 + up, rc, Vector2.ZERO, Vector2(L * 2.0, slope_len))
			k.quad("wood", e1, e0, r0, r1, Color(0.55, 0.42, 0.32), Vector2.ZERO, Vector2(L * 2.0, slope_len))
		# rive d'égout
		if sgn > 0:
			k.quad("wood", e0, e1, e1 + up, e0 + up, Color(0.45, 0.33, 0.24))
		else:
			k.quad("wood", e1, e0, e0 + up, e1 + up, Color(0.45, 0.33, 0.24))
		# rives des pignons
		for end in [-1.0, 1.0]:
			var ea: Vector3 = P.call(end * L, sgn * half, H - drop)
			var ra: Vector3 = P.call(end * L, 0.0, ytop)
			if (end > 0) == (sgn > 0):
				k.quad("wood", ea, ra, ra + up, ea + up, Color(0.45, 0.33, 0.24))
			else:
				k.quad("wood", ra, ea, ea + up, ra + up, Color(0.45, 0.33, 0.24))
	# faîtage
	var rr: Vector3 = (P.call(0.0, 0.0, ytop + th + 0.06))
	var he := Vector3(L, 0.09, 0.14) if ridge_x else Vector3(0.14, 0.09, L)
	k.box("roof", rr, he, f.b, rc.darkened(0.18), 63)
	# pignons (triangles de mur)
	for end in [-1.0, 1.0]:
		var a0: Vector3 = P.call(end * length * 0.5, -span * 0.5, H)
		var a1: Vector3 = P.call(end * length * 0.5, span * 0.5, H)
		var tp: Vector3 = P.call(end * length * 0.5, 0.0, H + rise)
		var flip = (end > 0) != ridge_x
		if flip: k.tri("plaster", a0, a1, tp, wc, Vector2(0, 0), Vector2(span, 0), Vector2(span * 0.5, rise))
		else: k.tri("plaster", a1, a0, tp, wc, Vector2(0, 0), Vector2(span, 0), Vector2(span * 0.5, rise))
		if timber:
			var mid: Vector3 = P.call(end * (length * 0.5 + 0.04), 0.0, H + rise * 0.5)
			var hb := Vector3(0.08, rise * 0.5, 0.08)
			k.box("wood", mid, hb, f.b, tc, 63)
			var mid2: Vector3 = P.call(end * (length * 0.5 + 0.04), 0.0, H + 0.08)
			k.box("wood", mid2, (Vector3(0.08, 0.08, span * 0.5) if ridge_x else Vector3(span * 0.5, 0.08, 0.08)), f.b, tc, 63)
		# petite fenêtre de grenier
		var wc2: Vector3 = P.call(end * (length * 0.5 + 0.01), 0.0, H + rise * 0.35)
		var nn: Vector3 = (f.b * (Vector3(end, 0, 0) if ridge_x else Vector3(0, 0, end))).normalized()
		var tg := Vector3(-nn.z, 0, nn.x)
		var aa := wc2 - tg * 0.35 - Vector3(0, 0.4, 0)
		if (end > 0) == ridge_x:
			k.quad("glass", aa + tg * 0.7, aa, aa + Vector3(0, 0.8, 0), aa + tg * 0.7 + Vector3(0, 0.8, 0), Color(0.0, 0, 0), Vector2.ZERO, Vector2(1, 1))
		else:
			k.quad("glass", aa, aa + tg * 0.7, aa + tg * 0.7 + Vector3(0, 0.8, 0), aa + Vector3(0, 0.8, 0), Color(0.0, 0, 0), Vector2.ZERO, Vector2(1, 1))

func _dormer(k: Kit, f: Frame, H: float, span: float, rise: float, ridge_x: bool, a: float, rc: Color, wc: Color, r: RandomNumberGenerator):
	var b := span * 0.5 - 1.0
	var y0 := H + rise * (1.0 - b / (span * 0.5))
	var c := Vector3(a, y0 + 0.65, b) if ridge_x else Vector3(b, y0 + 0.65, a)
	var he := Vector3(0.75, 0.8, 0.75)
	_box(k, f, "plaster", c - (Vector3(0, 0, 0.4) if ridge_x else Vector3(0.4, 0, 0)), he, wc, 63)
	var fn := Vector3(0, 0, 1) if ridge_x else Vector3(1, 0, 0)
	var tang := Vector3(fn.z, 0, -fn.x)
	var gc := c + fn * 0.36
	var aa: Vector3 = f.p(gc.x, gc.y, gc.z) - f.b * tang * 0.35 - Vector3(0, 0.45, 0)
	var t3: Vector3 = f.b * tang
	k.quad("glass", aa, aa + t3 * 0.7, aa + t3 * 0.7 + Vector3(0, 0.9, 0), aa + Vector3(0, 0.9, 0), Color(1.0 if r.randf() < 0.4 else 0.0, 0, 0), Vector2.ZERO, Vector2(1, 1))
	# petit toit à deux pans
	var top := c.y + 0.8
	for sgn in [-1.0, 1.0]:
		var p_e0: Vector3; var p_e1: Vector3; var p_r0: Vector3; var p_r1: Vector3
		if ridge_x:
			p_e0 = f.p(c.x + sgn * 0.95, top, c.z + 0.45); p_e1 = f.p(c.x + sgn * 0.95, top, c.z - 1.3)
			p_r0 = f.p(c.x, top + 0.6, c.z + 0.45); p_r1 = f.p(c.x, top + 0.6, c.z - 1.3)
		else:
			p_e0 = f.p(c.x + 0.45, top, c.z + sgn * 0.95); p_e1 = f.p(c.x - 1.3, top, c.z + sgn * 0.95)
			p_r0 = f.p(c.x + 0.45, top + 0.6, c.z); p_r1 = f.p(c.x - 1.3, top + 0.6, c.z)
		k.quad("roof", p_e0, p_e1, p_r1, p_r0, rc)
		k.quad("roof", p_e1, p_e0, p_r0, p_r1, rc)
	var g0: Vector3; var g1: Vector3; var gt: Vector3
	if ridge_x:
		g0 = f.p(c.x - 0.75, top, c.z + 0.36); g1 = f.p(c.x + 0.75, top, c.z + 0.36); gt = f.p(c.x, top + 0.55, c.z + 0.36)
	else:
		g0 = f.p(c.x + 0.36, top, c.z + 0.75); g1 = f.p(c.x + 0.36, top, c.z - 0.75); gt = f.p(c.x + 0.36, top + 0.55, c.z)
	k.tri("plaster", g0, g1, gt, wc)
	k.tri("plaster", g1, g0, gt, wc)

## ---------- quais ----------
func quays(k: Kit):
	for bank in [-1.0, 1.0]:
		var z := -214.0
		var step := 2.0
		while z < 214.0:
			var z1 := z + step
			var skip := false
			for br in g.bridges:
				if z1 > br.z - br.w * 0.5 - 0.2 and z < br.z + br.w * 0.5 + 0.2: skip = true
			var wa := g.river_w(z); var wb := g.river_w(z1)
			var xa = Gen.river_x(z) + bank * (wa - 0.5); var xb = Gen.river_x(z1) + bank * (wb - 0.5)
			var xa2 = Gen.river_x(z) + bank * (wa + 1.1); var xb2 = Gen.river_x(z1) + bank * (wb + 1.1)
			var top := Gen.GROUND + 0.06
			var A := Vector3(xa, -2.8, z); var B := Vector3(xb, -2.8, z1)
			var At := Vector3(xa, top, z); var Bt := Vector3(xb, top, z1)
			# mur côté eau
			if bank > 0:
				k.quad("stone", A, B, Bt, At, Color(0.86, 0.84, 0.8), Vector2(z + 300.0, -2.8), Vector2(step, top + 2.8))
			else:
				k.quad("stone", B, A, At, Bt, Color(0.86, 0.84, 0.8), Vector2(z + 300.0, -2.8), Vector2(step, top + 2.8))
			# dalle du quai
			var C := Vector3(xa2, top, z); var D := Vector3(xb2, top, z1)
			if bank > 0: k.quad("stone", At, Bt, D, C, Color(0.8, 0.78, 0.74))
			else: k.quad("stone", Bt, At, C, D, Color(0.8, 0.78, 0.74))
			# parapet
			if not skip:
				var pa := Vector3(xa + bank * 0.18, top, z); var pb := Vector3(xb + bank * 0.18, top, z1)
				var mid := (pa + pb) * 0.5 + Vector3(0, 0.45, 0)
				var dirv := (pb - pa).normalized()
				var bas := Basis(dirv.cross(Vector3.UP).normalized(), Vector3.UP, dirv).orthonormalized()
				# balustres
				k.box("stone", mid + Vector3(0, 0.38, 0), Vector3(0.22, 0.07, step * 0.5 + 0.01), bas, Color(0.9, 0.88, 0.84), 63)
				k.box("stone", mid - Vector3(0, 0.38, 0), Vector3(0.2, 0.07, step * 0.5 + 0.01), bas, Color(0.88, 0.86, 0.82), 63)
				for i in 3:
					var bp := pa.lerp(pb, (i + 0.5) / 3.0) + Vector3(0, 0.45, 0)
					k.cyl("stone", bp - Vector3(0, 0.32, 0), bp + Vector3(0, 0.32, 0), 0.07, 0.09, 6, Color(0.9, 0.88, 0.84), false)
			if not skip and int(z) % 8 == 0:
				var cz := z + 4.0
				var cx = Gen.river_x(cz) + bank * (g.river_w(cz) - 0.3)
				var dv := Gen.river_dir(cz)
				var cs := CollisionShape3D.new(); var bs := BoxShape3D.new(); bs.size = Vector3(0.5, 2.2, 8.4)
				cs.shape = bs
				cs.transform = Transform3D(Basis(Vector3.UP, atan2(dv.x, dv.y)), Vector3(cx, top + 0.9, cz))
				bodies.add_child(cs)
			z = z1

## ---------- ponts ----------
func bridge(k: Kit, br: Dictionary):
	var z: float = br.z
	var rx := Gen.river_x(z); var w := g.river_w(z)
	var bw: float = br.w
	var x0 := rx - w - 1.2; var x1 := rx + w + 1.2
	var top := Gen.GROUND + 0.08
	var len := x1 - x0
	var col := Color(0.9, 0.87, 0.82)
	if br.kind == "bois":
		var deck_y := top + 0.15
		_beam(k, "wood", Vector3(x0 - 1.0, deck_y, z), Vector3(x1 + 1.0, deck_y, z), Vector3(0.0, 0.1, bw * 0.5), Color(0.6, 0.45, 0.32))
		var np := int(len / 3.2)
		for i in np + 1:
			var x := x0 + len * i / np
			for s in [-1.0, 1.0]:
				k.box("wood", Vector3(x, deck_y + 0.55, z + s * (bw * 0.5 - 0.1)), Vector3(0.09, 0.55, 0.09), Basis.IDENTITY, Color(0.5, 0.36, 0.25))
				if i > 0 and i < np:
					k.box("wood", Vector3(x, (deck_y - 3.0) * 0.5, z + s * (bw * 0.5 - 0.3)), Vector3(0.16, (deck_y + 3.0) * 0.5, 0.16), Basis.IDENTITY, Color(0.4, 0.3, 0.22))
		for s in [-1.0, 1.0]:
			k.box("wood", Vector3((x0 + x1) * 0.5, deck_y + 1.08, z + s * (bw * 0.5 - 0.1)), Vector3(len * 0.5, 0.06, 0.08), Basis.IDENTITY, Color(0.55, 0.4, 0.28))
			k.box("wood", Vector3((x0 + x1) * 0.5, deck_y + 0.55, z + s * (bw * 0.5 - 0.1)), Vector3(len * 0.5, 0.04, 0.05), Basis.IDENTITY, Color(0.55, 0.4, 0.28))
		# poutres sous le tablier
		for s in [-1.0, 0.0, 1.0]:
			k.box("wood", Vector3((x0 + x1) * 0.5, deck_y - 0.3, z + s * (bw * 0.35)), Vector3(len * 0.5 + 1.0, 0.18, 0.12), Basis.IDENTITY, Color(0.38, 0.28, 0.2))
		_add_collider(Vector3((x0 + x1) * 0.5, deck_y - 0.05, z), Vector3(len * 0.5 + 1.5, 0.2, bw * 0.5), 0.0)
		return
	# pont en pierre : arches
	var narch := 3 if br.kind == "grand" else 1
	var hump := 0.6 if br.kind == "grand" else 0.9
	var deck := func(x: float) -> float:
		var t := (x - x0) / len
		return top + hump * sin(clampf(t, 0.0, 1.0) * PI)
	var thick := 0.9
	var pier := 1.8
	var span := (len - pier * (narch - 1)) / narch
	var seg := 48
	for side in [-1.0, 1.0]:
		var zs: float = z + side * bw * 0.5
		for i in seg:
			var xa := x0 + len * i / seg; var xb := x0 + len * (i + 1) / seg
			var ya: float = deck.call(xa); var yb: float = deck.call(xb)
			var ba := _arch_bottom(xa, x0, span, pier, narch, ya - thick)
			var bb := _arch_bottom(xb, x0, span, pier, narch, yb - thick)
			var A := Vector3(xa, ba, zs); var B := Vector3(xb, bb, zs); var C := Vector3(xb, yb, zs); var D := Vector3(xa, ya, zs)
			if side > 0: k.quad("stone", A, B, C, D, col, Vector2(xa, ba), Vector2(xb - xa, ya - ba))
			else: k.quad("stone", B, A, D, C, col, Vector2(xa, ba), Vector2(xb - xa, ya - ba))
			# intrados (dessous de l'arche)
			var A2 := Vector3(xa, ba, z - bw * 0.5); var B2 := Vector3(xb, bb, z - bw * 0.5)
			var A3 := Vector3(xa, ba, z + bw * 0.5); var B3 := Vector3(xb, bb, z + bw * 0.5)
			if side > 0: k.quad("stone", A2, B2, B3, A3, col.darkened(0.1))
			# chaussée pavée
			if side > 0:
				var P1 := Vector3(xa, ya, z - bw * 0.5 + 0.45); var P2 := Vector3(xb, yb, z - bw * 0.5 + 0.45)
				var P3 := Vector3(xb, yb, z + bw * 0.5 - 0.45); var P4 := Vector3(xa, ya, z + bw * 0.5 - 0.45)
				k.quad("cobble", P4, P3, P2, P1, Color(0.95, 0.93, 0.9), Vector2(xa, z), Vector2(xb - xa, bw - 0.9))
			# parapet plein
			var pz: float = zs - side * 0.22
			var pa := Vector3((xa + xb) * 0.5, (ya + yb) * 0.5 + 0.55, pz)
			var dirv := Vector3(xb - xa, yb - ya, 0).normalized()
			var bas := Basis(dirv, Vector3(-dirv.y, dirv.x, 0), Vector3(0, 0, 1))
			k.box("stone", pa, Vector3((xb - xa) * 0.5 / dirv.x + 0.01, 0.55, 0.22), bas, col, 63)
			k.box("stone", pa + Vector3(0, 0.6, 0), Vector3((xb - xa) * 0.5 / dirv.x + 0.02, 0.06, 0.28), bas, col.lightened(0.05), 63)
	# piles avec avant-becs
	for i in narch - 1:
		var px := x0 + span * (i + 1) + pier * (i + 0.5)
		var yp: float = deck.call(px)
		k.box("stone", Vector3(px, (yp - thick - 3.0) * 0.5, z), Vector3(pier * 0.5, (yp - thick + 3.0) * 0.5, bw * 0.5), Basis.IDENTITY, col.darkened(0.05), 15)
		for s in [-1.0, 1.0]:
			k.box("stone", Vector3(px, -0.8, z + s * (bw * 0.5 + 0.6)), Vector3(pier * 0.36, 1.6, 0.6), Basis(Vector3.UP, PI * 0.25), col.darkened(0.08), 63)
			# lampadaire sur la pile
			lamp(k, Vector3(px, yp, z + s * (bw * 0.5 - 0.3)), true)
	# collision : rampe en segments
	for i in 8:
		var xa := x0 + len * i / 8.0; var xb := x0 + len * (i + 1) / 8.0
		var ya: float = deck.call(xa); var yb: float = deck.call(xb)
		var cs := CollisionShape3D.new(); var bs := BoxShape3D.new()
		var L := Vector2(xb - xa, yb - ya).length()
		bs.size = Vector3(L + 0.05, 0.4, bw)
		cs.shape = bs
		var ang := atan2(yb - ya, xb - xa)
		cs.transform = Transform3D(Basis(Vector3(0, 0, 1), ang), Vector3((xa + xb) * 0.5, (ya + yb) * 0.5 - 0.2, z))
		bodies.add_child(cs)
	for s in [-1.0, 1.0]:
		_add_collider(Vector3((x0 + x1) * 0.5, top + 1.0, z + s * (bw * 0.5 - 0.22)), Vector3(len * 0.5, 0.6, 0.22), 0.0)

func _arch_bottom(x: float, x0: float, span: float, pier: float, narch: int, ymax: float) -> float:
	var t := x - x0
	for i in narch:
		var a0 := i * (span + pier)
		if t >= a0 and t <= a0 + span:
			var u := (t - a0) / span * 2.0 - 1.0
			var spring := -1.6
			return spring + (ymax - spring - 0.35) * sqrt(maxf(0.0, 1.0 - u * u))
	return -3.0

func _beam(k: Kit, mat: String, a: Vector3, b: Vector3, he: Vector3, col: Color):
	var c := (a + b) * 0.5
	k.box(mat, c, Vector3(a.distance_to(b) * 0.5, he.y, he.z), Basis.IDENTITY, col, 63)

## ---------- guilde Drakaina ----------
func guild_hall(k: Kit):
	var gp: Vector2 = g.guild.pos; var gs: Vector2 = g.guild.size
	var y0 := g.h(gp.x, gp.y) + 0.1
	var rot := -PI * 0.5   # façade vers l'ouest (la place)
	var f := Frame.new(Vector3(gp.x, y0, gp.y), rot)
	var w := gs.y; var d := gs.x
	var stone := Color(0.93, 0.9, 0.84); var plast := Color(0.95, 0.9, 0.8); var roof := Color(0.42, 0.3, 0.5)
	var H := 11.5
	_box(k, f, "stone", Vector3(0, 0.6, 0), Vector3(w * 0.5 + 0.3, 1.0, d * 0.5 + 0.3), stone, 31)
	_box(k, f, "stone", Vector3(0, 0.6 + 2.4, 0), Vector3(w * 0.5, 2.4, d * 0.5), stone, 15)
	_box(k, f, "plaster", Vector3(0, (4.8 + H) * 0.5, 0), Vector3(w * 0.5, (H - 4.8) * 0.5, d * 0.5), plast, 15)
	_box(k, f, "stone", Vector3(0, 4.85, 0), Vector3(w * 0.5 + 0.12, 0.12, d * 0.5 + 0.12), stone)
	_box(k, f, "stone", Vector3(0, 8.2, 0), Vector3(w * 0.5 + 0.08, 0.1, d * 0.5 + 0.08), stone)
	# grandes fenêtres et pilastres
	var r := RandomNumberGenerator.new(); r.seed = 77
	for fi in 2:
		var fn := Vector3(0, 0, 1) if fi == 0 else Vector3(0, 0, -1)
		var tang := Vector3(fn.z, 0, -fn.x)
		for i in 7:
			var lx := (i - 3) * 3.6
			_box(k, f, "stone", fn * (d * 0.5 + 0.1) + tang * (lx + 1.8) + Vector3(0, (4.8 + H) * 0.5, 0), _orient(Vector3(0.28, (H - 4.8) * 0.5, 0.1), fn), stone)
			if fi == 0 and i == 3: continue
			_window(k, f, fn, tang, d * 0.5, lx, 5.4, 1.4, 2.1, false, Color.WHITE, false, r, false, Color.WHITE)
			_window(k, f, fn, tang, d * 0.5, lx, 8.8, 1.3, 1.8, false, Color.WHITE, false, r, false, Color.WHITE)
			if i != 3: _window(k, f, fn, tang, d * 0.5, lx, 1.8, 1.2, 1.9, false, Color.WHITE, false, r, false, Color.WHITE)
	# grande porte en arc
	var fn0 := Vector3(0, 0, 1)
	_box(k, f, "wood", Vector3(0, 0.6 + 2.1, d * 0.5 + 0.04), Vector3(1.7, 2.1, 0.06), Color(0.35, 0.2, 0.14))
	_box(k, f, "stone", Vector3(0, 0.6 + 4.5, d * 0.5 + 0.1), Vector3(2.4, 0.3, 0.14), stone)
	for sx in [-1, 1]:
		_box(k, f, "stone", Vector3(sx * 2.05, 0.6 + 2.3, d * 0.5 + 0.12), Vector3(0.35, 2.3, 0.16), stone)
	_box(k, f, "stone", Vector3(0, 0.05, d * 0.5 + 2.0), Vector3(4.5, 0.25, 2.0), stone.darkened(0.05))
	_box(k, f, "stone", Vector3(0, 0.25, d * 0.5 + 1.2), Vector3(3.8, 0.25, 1.2), stone.darkened(0.03))
	# toit principal à deux pans + tour centrale
	_roof(k, f, H, d, w, d * 0.55, true, roof, plast, false, Color.WHITE)
	var tw := 6.0
	var TH := H + 9.0
	_box(k, f, "stone", Vector3(0, (H + TH) * 0.5, d * 0.5 - tw * 0.5 - 0.5), Vector3(tw * 0.5, (TH - H) * 0.5 + 2.0, tw * 0.5), stone, 31)
	for fi in 4:
		var fn = [Vector3(0, 0, 1), Vector3(0, 0, -1), Vector3(1, 0, 0), Vector3(-1, 0, 0)][fi]
		var tang := Vector3(fn.z, 0, -fn.x)
		var cc := Vector3(0, 0, d * 0.5 - tw * 0.5 - 0.5)
		var ff := Frame.new(f.p(cc.x, 0, cc.z), rot)
		_window(k, ff, fn, tang, tw * 0.5, 0.0, TH - 4.6, 1.5, 2.6, false, Color.WHITE, false, r, false, Color.WHITE)
	# flèche de la tour
	var tc := f.p(0, TH + 2.0, d * 0.5 - tw * 0.5 - 0.5)
	for i in 4:
		var a0 := PI * 0.5 * i + PI * 0.25; var a1 := a0 + PI * 0.5
		var R := tw * 0.75
		var p0 := tc + f.b * Vector3(cos(a0) * R, 0, sin(a0) * R)
		var p1 := tc + f.b * Vector3(cos(a1) * R, 0, sin(a1) * R)
		k.tri("roof", p1, p0, tc + Vector3(0, 8.5, 0), roof, Vector2(0, 0), Vector2(4, 0), Vector2(2, 8))
	k.cyl("metal", tc + Vector3(0, 8.4, 0), tc + Vector3(0, 10.0, 0), 0.06, 0.04, 6, Color(0.85, 0.7, 0.3))
	# bannières de la guilde (violet et or)
	for sx in [-1, 1]:
		var bp := f.p(sx * 5.4, 9.0, d * 0.5 + 0.35)
		var bn := f.b * Vector3(0, 0, 1)
		var bt := f.b * Vector3(1, 0, 0)
		k.quad("cloth", bp - bt * 0.9 - Vector3(0, 3.8, 0), bp + bt * 0.9 - Vector3(0, 3.8, 0), bp + bt * 0.9, bp - bt * 0.9, Color(0.36, 0.16, 0.5))
		k.quad("cloth", bp - bt * 0.5 - Vector3(0, 2.6, 0) + bn * 0.01, bp + bt * 0.5 - Vector3(0, 2.6, 0) + bn * 0.01, bp + bt * 0.5 - Vector3(0, 1.0, 0) + bn * 0.01, bp - bt * 0.5 - Vector3(0, 1.0, 0) + bn * 0.01, Color(0.95, 0.75, 0.25))
		k.cyl("metal", bp - bt * 1.0, bp + bt * 1.0, 0.04, 0.04, 6, Color(0.8, 0.65, 0.3))
	# enseigne
	var sp := f.p(0, 5.6, d * 0.5 + 0.18)
	k.box("wood", sp, Vector3(2.6, 0.5, 0.06), f.b, Color(0.3, 0.18, 0.12))
	k.box("cloth", sp + f.b * Vector3(0, 0, 0.07), Vector3(2.3, 0.32, 0.01), f.b, Color(0.95, 0.78, 0.3))
	_add_collider(Vector3(gp.x, y0 + H * 0.5, gp.y), Vector3(d * 0.5 + 0.3, H * 0.5 + 0.6, w * 0.5 + 0.3), rot)

## ---------- cathédrale ----------
func cathedral(k: Kit):
	var cp: Vector2 = g.cathedral.pos; var cs: Vector2 = g.cathedral.size
	var y0 := g.h(cp.x, cp.y) + 0.1
	var rot := PI * 0.5  # façade vers l'est (le fleuve)
	var f := Frame.new(Vector3(cp.x, y0, cp.y), rot)
	var w := cs.y; var L := cs.x
	var st := Color(0.9, 0.86, 0.78); var slate := Color(0.36, 0.4, 0.48)
	var H := 15.0
	# nef
	_box(k, f, "stone", Vector3(0, H * 0.5, 0), Vector3(w * 0.5, H * 0.5, L * 0.5), st, 15)
	_roof(k, f, H, w, L, w * 0.75, false, slate, st, false, Color.WHITE)
	# bas-côtés
	for sx in [-1, 1]:
		_box(k, f, "stone", Vector3(sx * (w * 0.5 + 2.5), 3.5, 0), Vector3(2.5, 3.5, L * 0.5 - 1.0), st.darkened(0.04), 31)
		# contreforts
		for i in 6:
			var z := -L * 0.5 + 3.5 + i * (L - 7.0) / 5.0
			_box(k, f, "stone", Vector3(sx * (w * 0.5 + 5.4), 3.0, z), Vector3(0.6, 3.0, 0.7), st.darkened(0.08))
			_box(k, f, "stone", Vector3(sx * (w * 0.5 + 0.5), 10.0, z), Vector3(0.5, 4.5, 0.6), st.darkened(0.06))
	# hautes fenêtres
	var r := RandomNumberGenerator.new(); r.seed = 5
	for sx in [-1, 1]:
		var fn := Vector3(sx, 0, 0); var tang := Vector3(0, 0, -sx)
		for i in 5:
			var z := -L * 0.5 + 6.0 + i * (L - 12.0) / 4.0
			_window(k, f, fn, tang, w * 0.5, z * -sx, 8.2, 1.5, 4.8, false, Color.WHITE, false, r, false, Color.WHITE)
	# clocher sur la façade
	var tz := L * 0.5 + 3.2
	var TW := 8.0; var TH := 30.0
	_box(k, f, "stone", Vector3(0, TH * 0.5, tz), Vector3(TW * 0.5, TH * 0.5, TW * 0.5), st, 31)
	for e in [9.0, 18.0, 26.0]:
		_box(k, f, "stone", Vector3(0, e, tz), Vector3(TW * 0.5 + 0.15, 0.15, TW * 0.5 + 0.15), st.lightened(0.05))
	for fi in 4:
		var fn = [Vector3(0, 0, 1), Vector3(0, 0, -1), Vector3(1, 0, 0), Vector3(-1, 0, 0)][fi]
		var tang := Vector3(fn.z, 0, -fn.x)
		var ff := Frame.new(f.p(0, 0, tz), rot)
		_window(k, ff, fn, tang, TW * 0.5, 0.0, 20.0, 1.4, 4.0, false, Color.WHITE, false, r, false, Color.WHITE)
		_window(k, ff, fn, tang, TW * 0.5, 0.0, 11.0, 1.0, 2.6, false, Color.WHITE, false, r, false, Color.WHITE)
	# rosace
	var rc := f.p(0, 11.0, tz + TW * 0.5 + 0.02)
	var nrm := f.b * Vector3(0, 0, 1); var tg := f.b * Vector3(1, 0, 0)
	for i in 16:
		var a0 := TAU * i / 16.0; var a1 := TAU * (i + 1) / 16.0
		k.tri("glass", rc, rc + (tg * cos(a1) + Vector3.UP * sin(a1)) * 1.6, rc + (tg * cos(a0) + Vector3.UP * sin(a0)) * 1.6, Color(1.0, 0, 0))
	# portail
	_box(k, f, "wood", Vector3(0, 2.3, tz + TW * 0.5 + 0.05), Vector3(1.5, 2.3, 0.06), Color(0.32, 0.2, 0.14))
	_box(k, f, "stone", Vector3(0, 4.9, tz + TW * 0.5 + 0.15), Vector3(2.3, 0.35, 0.18), st)
	for sx in [-1, 1]:
		_box(k, f, "stone", Vector3(sx * 1.9, 2.5, tz + TW * 0.5 + 0.18), Vector3(0.4, 2.5, 0.2), st)
	# flèche
	var tc := f.p(0, TH, tz)
	for i in 8:
		var a0 := TAU * i / 8.0 + PI / 8.0; var a1 := a0 + TAU / 8.0
		var R := TW * 0.58
		var p0 := tc + Vector3(cos(a0) * R, 0, sin(a0) * R); var p1 := tc + Vector3(cos(a1) * R, 0, sin(a1) * R)
		k.tri("roof", p0, p1, tc + Vector3(0, 16.0, 0), slate, Vector2(0, 0), Vector2(3, 0), Vector2(1.5, 16))
	k.cyl("metal", tc + Vector3(0, 15.8, 0), tc + Vector3(0, 18.5, 0), 0.07, 0.05, 6, Color(0.85, 0.72, 0.35))
	k.box("metal", tc + Vector3(0, 17.8, 0), Vector3(0.6, 0.05, 0.05), Basis.IDENTITY, Color(0.85, 0.72, 0.35))
	# clochetons d'angle
	for sx in [-1, 1]:
		for sz in [-1, 1]:
			var pc := f.p(sx * TW * 0.5, TH, tz + sz * TW * 0.5)
			k.cyl("roof", pc, pc + Vector3(0, 3.2, 0), 0.45, 0.02, 6, slate)
	_add_collider(Vector3(cp.x, y0 + H * 0.5, cp.y), Vector3(w * 0.5 + 5.0, H * 0.5, L * 0.5), rot)
	_add_collider(f.p(0, TH * 0.5, tz), Vector3(TW * 0.5, TH * 0.5, TW * 0.5), rot)

## ---------- place : fontaine, étals ----------
func plaza_props(k: Kit):
	var pc: Vector2 = g.plaza.get_center()
	var y0 := g.h(pc.x, pc.y)
	var c := Vector3(pc.x, y0, pc.y)
	var st := Color(0.9, 0.87, 0.82)
	# bassin octogonal
	for i in 8:
		var a0 := TAU * i / 8.0; var a1 := TAU * (i + 1) / 8.0
		var R := 4.2
		var p0 := c + Vector3(cos(a0) * R, 0, sin(a0) * R); var p1 := c + Vector3(cos(a1) * R, 0, sin(a1) * R)
		var mid := (p0 + p1) * 0.5 + Vector3(0, 0.45, 0)
		var dirv := (p1 - p0).normalized()
		var b := Basis(dirv, Vector3.UP, dirv.cross(Vector3.UP).normalized() * -1.0).orthonormalized()
		k.box("stone", mid, Vector3(p0.distance_to(p1) * 0.5 + 0.12, 0.45, 0.25), b, st, 63)
		k.box("stone", mid + Vector3(0, 0.5, 0), Vector3(p0.distance_to(p1) * 0.5 + 0.18, 0.06, 0.32), b, st.lightened(0.06), 63)
	# eau du bassin
	for i in 8:
		var a0 := TAU * i / 8.0; var a1 := TAU * (i + 1) / 8.0
		k.tri("glass", c + Vector3(0, 0.7, 0), c + Vector3(cos(a1) * 4.0, 0.7, sin(a1) * 4.0), c + Vector3(cos(a0) * 4.0, 0.7, sin(a0) * 4.0), Color(0, 0, 0))
	# colonne et vasques
	k.cyl("stone", c, c + Vector3(0, 3.2, 0), 0.45, 0.32, 10, st)
	k.cyl("stone", c + Vector3(0, 1.5, 0), c + Vector3(0, 1.75, 0), 1.7, 1.9, 12, st)
	k.cyl("stone", c + Vector3(0, 2.8, 0), c + Vector3(0, 3.0, 0), 0.9, 1.05, 12, st)
	# statue stylisée : un dragon (Drakaina) en pierre au sommet
	k.cyl("stone", c + Vector3(0, 3.2, 0), c + Vector3(0, 4.4, 0), 0.32, 0.22, 8, st.darkened(0.1))
	k.cyl("stone", c + Vector3(0, 4.4, 0), c + Vector3(0.4, 5.0, 0.2), 0.22, 0.12, 8, st.darkened(0.1))
	for s in [-1.0, 1.0]:
		k.tri("stone", c + Vector3(0, 4.2, 0), c + Vector3(s * 1.3, 4.9, -0.3), c + Vector3(s * 0.6, 3.8, -0.1), st.darkened(0.1))
		k.tri("stone", c + Vector3(0, 4.2, 0), c + Vector3(s * 0.6, 3.8, -0.1), c + Vector3(s * 1.3, 4.9, -0.3), st.darkened(0.1))
	var cs := CollisionShape3D.new(); var cy := CylinderShape3D.new(); cy.radius = 4.4; cy.height = 1.4
	cs.shape = cy; cs.position = c + Vector3(0, 0.6, 0); bodies.add_child(cs)
	# étals du marché
	var cols := [Color(0.75, 0.18, 0.16), Color(0.2, 0.4, 0.7), Color(0.85, 0.65, 0.2), Color(0.3, 0.55, 0.3), Color(0.55, 0.25, 0.55)]
	var P: Rect2 = g.plaza
	var spots := []
	for i in 5: spots.append([Vector2(P.position.x + 9 + i * 11.5, P.position.y + 9), 0.0])
	for i in 4: spots.append([Vector2(P.position.x + 12 + i * 12.5, P.end.y - 9), PI])
	var si := 0
	for sp in spots:
		var p2: Vector2 = sp[0]
		if p2.distance_to(pc) < 8.0: continue
		var y := g.h(p2.x, p2.y)
		var ff := Frame.new(Vector3(p2.x, y, p2.y), sp[1])
		var cc: Color = cols[si % cols.size()]; si += 1
		# comptoir
		_box(k, ff, "wood", Vector3(0, 0.5, 0.5), Vector3(1.5, 0.5, 0.45), Color(0.6, 0.45, 0.3))
		for sx in [-1, 1]:
			for sz in [-1, 1]:
				_box(k, ff, "wood", Vector3(sx * 1.5, 1.25, sz * 0.9), Vector3(0.05, 1.25, 0.05), Color(0.5, 0.36, 0.25))
		# toile rayée
		for i in 6:
			var x0 := -1.6 + i * 3.2 / 6.0; var x1 := x0 + 3.2 / 6.0
			var ccol: Color = cc if i % 2 == 0 else Color(0.95, 0.93, 0.88)
			k.quad("cloth", ff.p(x0, 2.35, 1.25), ff.p(x1, 2.35, 1.25), ff.p(x1, 2.75, -1.0), ff.p(x0, 2.75, -1.0), ccol)
		# marchandises : caisses colorées
		for i in 5:
			var fc: Color = [Color(0.9, 0.3, 0.2), Color(0.95, 0.75, 0.2), Color(0.4, 0.7, 0.25), Color(0.8, 0.5, 0.2), Color(0.6, 0.2, 0.4)][(i + si) % 5]
			_box(k, ff, "wood", Vector3(-1.2 + i * 0.6, 1.08, 0.55), Vector3(0.26, 0.08, 0.3), Color(0.55, 0.4, 0.27))
			_box(k, ff, "flower", Vector3(-1.2 + i * 0.6, 1.2, 0.55), Vector3(0.22, 0.06, 0.25), fc)
		_add_collider(Vector3(p2.x, y + 0.6, p2.y), Vector3(1.6, 0.6, 1.0), sp[1])
	# bancs
	for i in 4:
		var a := TAU * i / 4.0 + PI * 0.25
		var bp := c + Vector3(cos(a) * 9.0, 0, sin(a) * 9.0)
		var b := Basis(Vector3.UP, -a + PI * 0.5)
		k.box("wood", bp + Vector3(0, 0.45, 0), Vector3(1.0, 0.04, 0.22), b, Color(0.55, 0.4, 0.27))
		k.box("wood", bp + b * Vector3(0, 0.75, -0.2), Vector3(1.0, 0.18, 0.03), b, Color(0.55, 0.4, 0.27))
		for s in [-1.0, 1.0]:
			k.box("metal", bp + b * Vector3(s * 0.85, 0.22, 0), Vector3(0.04, 0.22, 0.2), b, Color.WHITE)

## ---------- lampadaire ----------
func lamp(k: Kit, p: Vector3, on_bridge := false):
	var y := p.y if on_bridge else g.h(p.x, p.z)
	var b := Vector3(p.x, y, p.z)
	var hgt := 3.6 if on_bridge else 4.2
	k.cyl("metal", b, b + Vector3(0, 0.5, 0), 0.16, 0.11, 8, Color.WHITE)
	k.cyl("metal", b + Vector3(0, 0.5, 0), b + Vector3(0, hgt, 0), 0.07, 0.05, 8, Color.WHITE)
	k.box("metal", b + Vector3(0, hgt + 0.05, 0), Vector3(0.22, 0.04, 0.22), Basis.IDENTITY, Color.WHITE)
	k.box("lamp", b + Vector3(0, hgt + 0.32, 0), Vector3(0.17, 0.24, 0.17), Basis.IDENTITY, Color.WHITE)
	k.cyl("metal", b + Vector3(0, hgt + 0.56, 0), b + Vector3(0, hgt + 0.85, 0), 0.26, 0.02, 4, Color.WHITE)
	lamp_nodes.append(b + Vector3(0, hgt + 0.3, 0))
	if not on_bridge:
		var cs := CollisionShape3D.new(); var cy := CylinderShape3D.new(); cy.radius = 0.15; cy.height = hgt
		cs.shape = cy; cs.position = b + Vector3(0, hgt * 0.5, 0); bodies.add_child(cs)
