class_name Houses extends Node3D
## Les maisons des 74 villes et villages de la 1.5.0, reconstruites en détail : soubassement de pierre,
## colombages ou chaînages d'angle, fenêtres encadrées avec volets et jardinières, porte et lanterne,
## toit de tuiles débordant, cheminée, balcon, tourelle, devanture de boutique…
## Chaque forme (A à E) a plusieurs variantes partagées par instances ; chaque maison garde sa palette.

const FH := 3.1
const Y0 := 0.7
const SCALES := {"plaster": 3.0, "stone": 2.4, "wood": 1.6, "paint": 1.4, "roof": 2.2, "glass": 1.0, "metal": 1.0, "flower": 1.0, "lamp": 1.0, "cloth": 1.2}
const VARIANTS := 3
const ROLE_SIGN := {"taverne": "Taverne", "epicerie": "Épicerie", "tailleur": "Tailleur", "boutique": "Boutique", "armurerie": "Armurerie"}
const FLOWERS := [Color(0.9, 0.16, 0.24), Color(0.98, 0.85, 0.25), Color(0.98, 0.5, 0.82), Color(0.98, 0.98, 0.98), Color(1.0, 0.5, 0.2)]
var mats := {}
var protos := {}        # "A1" -> [hi, lo]
var pal_tex: ImageTexture
var boxes := []         # collisions : [Transform3D, demi-tailles]
var cyls := []          # tourelles : [Vector3, rayon, hauteur]
var lamps := []         # lanternes de porte (lumières la nuit)
var hi_range := 230.0
var lo_range := 1500.0

static func sl(slot: int, k := 1.0) -> Color:
	return Color(k, k, k, slot * 0.1)
const WALL := 1
const ROOF := 2
const WOOD := 3
const SHUT := 4
const STONE := 5

func _tex(n: String) -> Texture2D:
	return load("res://assets/tex/%s.png" % n)

func _mat(alb: String, avg: Vector3, rough: float, detail := 1.0, contrast := 1.0, mode := 0, metal := 0.0) -> ShaderMaterial:
	var m := ShaderMaterial.new(); m.shader = load("res://shaders/maison.gdshader")
	if alb != "":
		m.set_shader_parameter("alb", _tex(alb + "_alb")); m.set_shader_parameter("nrm", _tex(alb + "_nrm"))
	m.set_shader_parameter("avg", avg); m.set_shader_parameter("rough", rough)
	m.set_shader_parameter("detail", detail); m.set_shader_parameter("contrast", contrast)
	m.set_shader_parameter("mode", mode); m.set_shader_parameter("metal", metal)
	m.set_shader_parameter("pal", pal_tex)
	return m

func _make_palette():
	var hs: Array = WD.d.hs
	var img := Image.create(5, hs.size() + 1, false, Image.FORMAT_RGBF)
	for j in hs.size():
		for i in 5:
			img.set_pixel(i, j, Color.html(hs[j][i]).srgb_to_linear())
	for i in 5: img.set_pixel(i, hs.size(), Color(0.8, 0.8, 0.8))
	pal_tex = ImageTexture.create_from_image(img)

func _make_mats():
	mats["plaster"] = _mat("plaster", Vector3(0.83, 0.803, 0.757), 0.92, 0.9, 0.9)
	mats["stone"] = _mat("ashlar", Vector3(0.243, 0.212, 0.167), 0.86, 1.0, 1.0)
	mats["wood"] = _mat("wood", Vector3(0.214, 0.103, 0.041), 0.8, 0.9, 1.0)
	mats["paint"] = _mat("plaster", Vector3(0.83, 0.803, 0.757), 0.6, 0.35, 1.0)
	mats["roof"] = _mat("roof", Vector3(0.482, 0.45, 0.42), 0.82, 1.0, 1.15)
	mats["glass"] = _mat("", Vector3.ONE, 0.1, 0.0, 1.0, 1)
	mats["lamp"] = _mat("", Vector3.ONE, 0.3, 0.0, 1.0, 2)
	mats["metal"] = _mat("rock", Vector3(0.211, 0.2, 0.177), 0.45, 0.2, 1.0, 0, 0.7)
	mats["flower"] = _mat("grass", Vector3(0.075, 0.131, 0.023), 0.85, 0.4)
	mats["cloth"] = _mat("plaster", Vector3(0.83, 0.803, 0.757), 0.95, 0.4)

## ---------- géométrie d'une maison (repère local : porte vers +Z, base au sol) ----------
func _fb(fn: Vector3) -> Basis:
	return Basis(Vector3(fn.z, 0, -fn.x), Vector3.UP, fn)

func _window(k: Kit, fn: Vector3, fd: float, u: float, yb: float, ww: float, wh: float, shut: bool, fbox: bool, timber: bool, r: RandomNumberGenerator):
	var B := _fb(fn); var tg := B.x
	var c := fn * fd + tg * u + Vector3(0, yb + wh * 0.5, 0)
	k.box("glass", c - fn * 0.03, Vector3(ww * 0.5, wh * 0.5, 0.02), B, Color.WHITE, 1)
	var fm := "wood" if timber else "stone"
	var fc := sl(WOOD) if timber else sl(STONE, 1.08)
	for sx in [-1.0, 1.0]:
		k.box(fm, c + tg * (sx * (ww * 0.5 + 0.06)) + fn * 0.04, Vector3(0.07, wh * 0.5 + 0.06, 0.07), B, fc, 63 - 32 - 16)
	k.box(fm, c + Vector3(0, wh * 0.5 + 0.08, 0) + fn * 0.05, Vector3(ww * 0.5 + 0.14, 0.08, 0.08), B, fc, 63 - 32)
	k.box("stone", c - Vector3(0, wh * 0.5 + 0.05, 0) + fn * 0.1, Vector3(ww * 0.5 + 0.18, 0.055, 0.12), B, sl(STONE, 1.1))
	k.box("paint", c + fn * 0.0, Vector3(0.025, wh * 0.5, 0.025), B, Color(0.95, 0.94, 0.9), 1 + 4 + 8)
	k.box("paint", c + Vector3(0, wh * 0.08, 0), Vector3(ww * 0.5, 0.025, 0.025), B, Color(0.95, 0.94, 0.9), 1 + 16 + 32)
	if shut:
		for sx in [-1.0, 1.0]:
			var ang = r.randf_range(0.0, 0.3) * sx
			var sc = c + tg * (sx * (ww * 0.5 + 0.12 + 0.28)) + fn * (0.07 + absf(ang) * 0.1)
			var SB := B * Basis(Vector3.UP, ang)
			k.box("paint", sc, Vector3(0.28, wh * 0.5 + 0.02, 0.025), SB, sl(SHUT))
			for i in 3:
				k.box("paint", sc + fn * 0.028 + Vector3(0, -wh * 0.32 + i * wh * 0.32, 0), Vector3(0.25, 0.022, 0.01), SB, sl(SHUT, 0.8), 1 + 16)
	if fbox:
		var bc := c - Vector3(0, wh * 0.5 + 0.2, 0) + fn * 0.24
		k.box("wood", bc, Vector3(ww * 0.5 + 0.06, 0.12, 0.13), B, Color(0.5, 0.34, 0.22))
		var fcol: Color = FLOWERS[r.randi() % FLOWERS.size()]
		for i in 5:
			var x := -ww * 0.42 + ww * 0.84 * i / 4.0
			var lp := bc + tg * x + Vector3(0, 0.17 + r.randf() * 0.05, 0)
			k.box("flower", lp, Vector3(0.11, 0.08, 0.09), B * Basis(Vector3.UP, r.randf() * 1.5), Color(0.25, 0.48, 0.2))
			k.box("flower", lp + Vector3(0, 0.1, 0) + fn * 0.03, Vector3(0.06, 0.05, 0.06), B, fcol)

func _door(k: Kit, fn: Vector3, fd: float, u: float, wide := false):
	var B := _fb(fn); var tg := B.x
	var dw := 1.6 if wide else 1.2; var dh := 2.45
	var c := fn * (fd + 0.02) + tg * u + Vector3(0, Y0 + dh * 0.5, 0)
	k.box("wood", c, Vector3(dw * 0.5, dh * 0.5, 0.05), B, Color(0.36, 0.23, 0.13), 1)
	for i in 3:
		k.box("wood", c + fn * 0.05 + tg * (-dw * 0.33 + i * dw * 0.33), Vector3(dw * 0.12, dh * 0.45, 0.02), B, Color(0.42, 0.27, 0.16), 1 + 4 + 8)
	for i in 2:
		k.box("metal", c + fn * 0.08 + Vector3(0, -dh * 0.28 + i * dh * 0.56, 0), Vector3(dw * 0.44, 0.03, 0.012), B, Color(0.2, 0.2, 0.22), 1 + 16 + 32)
	k.box("metal", c + fn * 0.1 + tg * (dw * 0.32), Vector3(0.035, 0.035, 0.04), B, Color(0.95, 0.78, 0.3))
	for sx in [-1.0, 1.0]:
		k.box("stone", c + tg * (sx * (dw * 0.5 + 0.13)) + fn * 0.05, Vector3(0.13, dh * 0.5 + 0.1, 0.09), B, sl(STONE, 1.1), 63 - 32)
	k.box("stone", c + Vector3(0, dh * 0.5 + 0.2, 0) + fn * 0.06, Vector3(dw * 0.5 + 0.3, 0.15, 0.11), B, sl(STONE, 1.1))
	# marches
	k.box("stone", fn * (fd + 0.45) + tg * u + Vector3(0, Y0 - 0.2, 0), Vector3(dw * 0.5 + 0.35, 0.2, 0.42), B, sl(STONE, 0.95))
	k.box("stone", fn * (fd + 0.95) + tg * u + Vector3(0, Y0 - 0.55, 0), Vector3(dw * 0.5 + 0.45, 0.22, 0.4), B, sl(STONE, 0.9))
	# lanterne au-dessus de la porte
	var lp := c + Vector3(0, dh * 0.5 + 0.75, 0) + fn * 0.32
	k.box("metal", lp - fn * 0.17 + Vector3(0, 0.12, 0), Vector3(0.02, 0.02, 0.17), B, Color(0.15, 0.15, 0.16))
	k.box("metal", lp + Vector3(0, 0.17, 0), Vector3(0.12, 0.025, 0.12), B, Color(0.15, 0.15, 0.16))
	k.box("lamp", lp, Vector3(0.09, 0.14, 0.09), B)
	k.box("metal", lp - Vector3(0, 0.16, 0), Vector3(0.1, 0.02, 0.1), B, Color(0.15, 0.15, 0.16))

func _roof(k: Kit, w: float, d: float, H: float, rh: float, timber: bool, lod: int):
	var ov := 0.55; var og := 0.4; var th := 0.16
	var X := w * 0.5 + og; var Z := d * 0.5 + ov
	var drop := ov * rh / (d * 0.5)
	var ye := H - drop; var yt := H + rh
	var up := Vector3(0, th, 0)
	for s in [1.0, -1.0]:
		var e0 := Vector3(-X, ye, s * Z); var e1 := Vector3(X, ye, s * Z)
		var r0 := Vector3(-X, yt, 0); var r1 := Vector3(X, yt, 0)
		var slen := e0.distance_to(r0)
		if s > 0:
			k.quad("roof", e0 + up, e1 + up, r1 + up, r0 + up, sl(ROOF), Vector2.ZERO, Vector2(X * 2.0, slen))
			k.quad("wood", e1, e0, r0, r1, Color(0.5, 0.38, 0.28), Vector2.ZERO, Vector2(X * 2.0, slen))
			k.quad("wood", e0, e1, e1 + up, e0 + up, sl(WOOD, 0.85))
		else:
			k.quad("roof", e1 + up, e0 + up, r0 + up, r1 + up, sl(ROOF), Vector2.ZERO, Vector2(X * 2.0, slen))
			k.quad("wood", e0, e1, r1, r0, Color(0.5, 0.38, 0.28), Vector2.ZERO, Vector2(X * 2.0, slen))
			k.quad("wood", e1, e0, e0 + up, e1 + up, sl(WOOD, 0.85))
		# rives de pignon
		for ex in [-1.0, 1.0]:
			var ea := Vector3(ex * X, ye, s * Z); var ra := Vector3(ex * X, yt, 0)
			if (ex > 0) == (s > 0): k.quad("wood", ea, ra, ra + up, ea + up, sl(WOOD, 0.85))
			else: k.quad("wood", ra, ea, ea + up, ra + up, sl(WOOD, 0.85))
		if lod == 0:
			# rangées de tuiles (ombres légères) et gouttière
			for i in range(1, 7):
				var f := i / 7.0
				var a := e0.lerp(r0, f) + up * 1.15; var b := e1.lerp(r1, f) + up * 1.15
				var a2 := e0.lerp(r0, f + 0.025) + up * 1.15; var b2 := e1.lerp(r1, f + 0.025) + up * 1.15
				if s > 0: k.quad("roof", a, b, b2, a2, sl(ROOF, 0.72))
				else: k.quad("roof", b, a, a2, b2, sl(ROOF, 0.72))
			k.cyl("metal", Vector3(-X, ye - 0.06, s * (Z + 0.05)), Vector3(X, ye - 0.06, s * (Z + 0.05)), 0.07, 0.07, 6, Color(0.42, 0.44, 0.46), false)
	# faîtage
	k.box("roof", Vector3(0, yt + th + 0.05, 0), Vector3(X + 0.05, 0.1, 0.17), Basis.IDENTITY, sl(ROOF, 0.7))
	# pignons
	for ex in [-1.0, 1.0]:
		var a0 := Vector3(ex * w * 0.5, H, -d * 0.5); var a1 := Vector3(ex * w * 0.5, H, d * 0.5); var tp := Vector3(ex * w * 0.5, yt, 0)
		if ex > 0: k.tri("plaster", a1, a0, tp, sl(WALL), Vector2(0, 0), Vector2(d, 0), Vector2(d * 0.5, rh))
		else: k.tri("plaster", a0, a1, tp, sl(WALL), Vector2(0, 0), Vector2(d, 0), Vector2(d * 0.5, rh))
		var fn := Vector3(ex, 0, 0)
		if timber and lod == 0:
			var B := _fb(fn)
			k.box("wood", Vector3(ex * (w * 0.5 + 0.03), H + rh * 0.45, 0), Vector3(0.08, rh * 0.45, 0.08), B, sl(WOOD))
			k.box("wood", Vector3(ex * (w * 0.5 + 0.03), H + 0.08, 0), Vector3(d * 0.5, 0.08, 0.08), B, sl(WOOD))
		if lod == 0:
			# lucarne de grenier
			var B2 := _fb(fn)
			var gc := Vector3(ex * (w * 0.5 + 0.01), H + rh * 0.32, 0)
			k.box("glass", gc, Vector3(0.32, 0.38, 0.02), B2, Color.WHITE, 1)
			k.box("wood", gc + fn * 0.04 + Vector3(0, 0.42, 0), Vector3(0.42, 0.05, 0.05), B2, sl(WOOD))
			k.box("wood", gc + fn * 0.04 - Vector3(0, 0.42, 0), Vector3(0.42, 0.05, 0.07), B2, sl(WOOD))

func build_house(sh: String, v: int, lod: int) -> ArrayMesh:
	var dims: Array = WD.d.hsh[sh]
	var w: float = dims[0]; var d: float = dims[1]; var fl := int(dims[2]); var rh: float = dims[3]
	var k := Kit.new(SCALES)
	var r := RandomNumberGenerator.new(); r.seed = hash(sh) + v * 7919 + lod
	var X := w * 0.5; var Z := d * 0.5
	var wh := Y0 + fl * FH
	var stone := sh == "A" or sh == "D"
	var timber := v == 1 and not stone
	var shutters := v != 2
	var B0 := Basis.IDENTITY
	# soubassement
	k.box("stone", Vector3(0, (-1.6 + Y0) * 0.5, 0), Vector3(X + 0.15, (Y0 + 1.6) * 0.5, Z + 0.15), B0, sl(STONE), 15 + 16)
	if lod == 0:
		k.box("stone", Vector3(0, Y0 + 0.04, 0), Vector3(X + 0.2, 0.05, Z + 0.2), B0, sl(STONE, 0.85), 15 + 16)
	# murs
	if stone:
		k.box("stone", Vector3(0, Y0 + FH * 0.5, 0), Vector3(X, FH * 0.5, Z), B0, sl(STONE, 1.05), 15)
		k.box("plaster", Vector3(0, (Y0 + FH + wh) * 0.5, 0), Vector3(X, (wh - Y0 - FH) * 0.5, Z), B0, sl(WALL), 15)
	else:
		k.box("plaster", Vector3(0, (Y0 + wh) * 0.5, 0), Vector3(X, (wh - Y0) * 0.5, Z), B0, sl(WALL), 15)
	var faces := [[Vector3(0, 0, 1), w, Z], [Vector3(0, 0, -1), w, Z], [Vector3(1, 0, 0), d, X], [Vector3(-1, 0, 0), d, X]]
	var nb := maxi(2, floori(w / 2.6))
	var du := 0.0 if sh == "E" else -X + (floori(nb / 2.0) + 0.5) * w / nb
	if lod == 1:
		# version lointaine : vitres plates, porte sombre, cheminée
		for f in fl:
			var yb := Y0 + f * FH + 0.85
			for fi in 4:
				var fn: Vector3 = faces[fi][0]; var flen: float = faces[fi][1]; var fd: float = faces[fi][2]
				var cnt := nb if fi < 2 else maxi(1, floori(d / 3.2))
				for i in cnt:
					var u := -flen * 0.5 + (i + 0.5) * flen / cnt
					if f == 0 and fi == 0 and (absf(u - du) < 0.8 or sh == "E"): continue
					k.box("glass", fn * (fd + 0.01) + _fb(fn).x * u + Vector3(0, yb + 0.67, 0), Vector3(0.52, 0.67, 0.02), _fb(fn), Color.WHITE, 1)
		k.box("wood", Vector3(du, Y0 + 1.22, Z + 0.02), Vector3(0.6, 1.22, 0.02), B0, Color(0.3, 0.2, 0.12), 1)
		_roof(k, w, d, wh, rh, false, 1)
		if sh != "E":
			k.box("stone", Vector3(X * 0.45, wh + rh * 0.55 + 0.5, -Z * 0.4), Vector3(0.42, rh * 0.45 + 0.6, 0.42), B0, sl(STONE), 15 + 16)
		if sh == "D": _tower(k, X, Z, wh, fl, 1, r)
		return k.commit_mesh(mats)
	# chaînages d'angle (pierre) ou poteaux d'angle (bois)
	if timber:
		for sx in [-1.0, 1.0]:
			for sz in [-1.0, 1.0]:
				k.box("wood", Vector3(sx * (X - 0.1), (Y0 + wh) * 0.5, sz * (Z - 0.1)), Vector3(0.15, (wh - Y0) * 0.5, 0.15), B0, sl(WOOD))
	else:
		var yq := Y0 + 0.2; var alt := false
		while yq < wh - 0.25:
			for sx in [-1.0, 1.0]:
				for sz in [-1.0, 1.0]:
					var lx := 0.36 if alt else 0.22
					var lz := 0.22 if alt else 0.36
					k.box("stone", Vector3(sx * (X - lx + 0.03), yq, sz * (Z + 0.03)), Vector3(lx, 0.16, 0.03), B0, sl(STONE, 1.1), 1 + 2 + 16 + 32)
					k.box("stone", Vector3(sx * (X + 0.03), yq, sz * (Z - lz + 0.03)), Vector3(0.03, 0.16, lz), B0, sl(STONE, 1.1), 4 + 8 + 16 + 32)
			alt = not alt
			yq += 0.37
	# bandeaux d'étage
	for f in range(1, fl + 1):
		var y := Y0 + f * FH - 0.12
		if f == fl: y = wh - 0.1
		k.box("wood" if timber else "stone", Vector3(0, y, 0), Vector3(X + 0.07, 0.1, Z + 0.07), B0, sl(WOOD) if timber else sl(STONE, 1.05), 15 + 32)
	# colombages : poteaux et croix de Saint-André aux étages
	if timber:
		for fi in 4:
			var fn: Vector3 = faces[fi][0]; var flen: float = faces[fi][1]; var fd: float = faces[fi][2] + 0.03
			var B := _fb(fn); var tg := B.x
			for f in range(1, fl):
				var ya := Y0 + f * FH; var yb := ya + FH - 0.2
				var npost := maxi(2, int(flen / 1.3) + 1)
				for i in npost:
					var u := -flen * 0.5 + 0.12 + (flen - 0.24) * i / (npost - 1)
					k.box("wood", fn * fd + tg * u + Vector3(0, (ya + yb) * 0.5, 0), Vector3(0.08, (yb - ya) * 0.5, 0.05), B, sl(WOOD), 1 + 4 + 8)
				for sx in [-1.0, 1.0]:
					var u0: float = sx * (flen * 0.5 - 0.78)
					var ang := atan2(yb - ya, 1.2)
					var Lb := sqrt(pow(yb - ya, 2) + 1.44) * 0.5
					k.box("wood", fn * fd + tg * u0 + Vector3(0, (ya + yb) * 0.5, 0), Vector3(0.07, Lb, 0.045), B * Basis(Vector3(0, 0, 1), ang * sx), sl(WOOD), 1 + 4 + 8)
	# fenêtres
	for f in fl:
		var yb := Y0 + f * FH + 0.85
		for fi in 4:
			var fn: Vector3 = faces[fi][0]; var flen: float = faces[fi][1]; var fd: float = faces[fi][2]
			var cnt := nb if fi < 2 else maxi(1, floori(d / 3.2))
			for i in cnt:
				var u := -flen * 0.5 + (i + 0.5) * flen / cnt
				if f == 0 and fi == 0:
					if absf(u - du) < 0.9 or sh == "E": continue
				if sh == "B" and fi == 0 and f == 1 and absf(u) < 1.9: continue
				if sh == "D" and fi in [0, 2] and u > flen * 0.5 - 1.9: continue
				if sh == "D" and fi == 2 and u > flen * 0.5 - 2.2: continue
				var ww := 1.05 if fi == 0 else 0.95
				var hh := 1.35 if fi == 0 else 1.3
				var sh_ok := shutters and (fi == 0 or (fi >= 2 and f > 0))
				var fb := (fi == 0 and (f > 0 or sh == "C")) and v != 2
				_window(k, fn, fd, u, yb, ww, hh, sh_ok, fb, timber, r)
	# porte
	_door(k, Vector3(0, 0, 1), Z, du, sh == "E")
	_roof(k, w, d, wh, rh, timber, 0)
	# cheminée
	if sh != "E":
		var cx := X * 0.45; var cz := -Z * 0.4
		var top := wh + rh * (1.0 - absf(cz) / (Z + 0.55)) + 1.0
		k.box("stone", Vector3(cx, (wh + top) * 0.5, cz), Vector3(0.42, (top - wh) * 0.5, 0.42), B0, sl(STONE), 15)
		k.box("stone", Vector3(cx, top + 0.08, cz), Vector3(0.52, 0.08, 0.52), B0, sl(STONE, 0.8))
		k.box("metal", Vector3(cx, top + 0.3, cz), Vector3(0.16, 0.14, 0.16), B0, Color(0.25, 0.25, 0.26), 15 + 16)
	match sh:
		"E": _shopfront(k, X, Z, r)
		"B": _balcony(k, Z, r)
		"C": _dormer(k, Z, wh, rh)
		"D": _tower(k, X, Z, wh, fl, 0, r)
	return k.commit_mesh(mats)

func _shopfront(k: Kit, X: float, Z: float, r: RandomNumberGenerator):
	var fn := Vector3(0, 0, 1); var B := _fb(fn)
	for u in [-X * 0.55, X * 0.55]:
		var c := Vector3(u, Y0 + 0.45 + 0.9, Z + 0.02)
		k.box("glass", c, Vector3(1.1, 0.9, 0.02), B, Color.WHITE, 1)
		k.box("wood", c + Vector3(0, 0.96, 0.04), Vector3(1.22, 0.07, 0.07), B, sl(WOOD))
		k.box("wood", c - Vector3(0, 0.96, -0.08), Vector3(1.25, 0.09, 0.14), B, sl(WOOD))
		for sx in [-1.0, 0.0, 1.0]:
			k.box("wood", c + Vector3(sx * 1.12, 0, 0.04), Vector3(0.05, 0.9, 0.05), B, sl(WOOD), 1 + 4 + 8)
		# étal devant la vitrine
		k.box("wood", c + Vector3(0, -0.95, 0.55), Vector3(1.0, 0.04, 0.32), B, Color(0.55, 0.38, 0.24))
		for i in 4:
			var cc: Color = [Color(0.85, 0.3, 0.2), Color(0.95, 0.75, 0.25), Color(0.4, 0.7, 0.3), Color(0.7, 0.45, 0.25)][(i + int(u > 0)) % 4]
			k.box("flower", c + Vector3(-0.72 + i * 0.48, -0.82, 0.55), Vector3(0.2, 0.09, 0.2), B, cc)
	# auvent rayé
	var n := 8; var y := Y0 + FH - 0.45
	for i in n:
		var x := -X + (i + 0.5) * X * 2.0 / n
		var col := sl(SHUT) if i % 2 == 0 else Color(0.95, 0.93, 0.88)
		var a := Vector3(x - X / n, y + 0.55, Z + 0.05); var b := Vector3(x + X / n, y + 0.55, Z + 0.05)
		var c2 := Vector3(x + X / n, y - 0.05, Z + 1.55); var d2 := Vector3(x - X / n, y - 0.05, Z + 1.55)
		k.quad("cloth", d2, c2, b, a, col)
		k.quad("cloth", a, b, c2, d2, col)
		k.quad("cloth", d2, c2, c2 - Vector3(0, 0.28, 0), d2 - Vector3(0, 0.28, 0), col)
	# enseigne au-dessus de la porte
	k.box("wood", Vector3(0, Y0 + FH + 0.25, Z + 0.08), Vector3(1.7, 0.36, 0.06), B, sl(WOOD))
	k.box("paint", Vector3(0, Y0 + FH + 0.25, Z + 0.15), Vector3(1.5, 0.26, 0.02), B, Color(0.92, 0.86, 0.66), 1)

func _balcony(k: Kit, Z: float, r: RandomNumberGenerator):
	var B := _fb(Vector3(0, 0, 1))
	var y := Y0 + FH
	k.box("stone", Vector3(0, y - 0.1, Z + 0.6), Vector3(1.8, 0.1, 0.6), B, sl(STONE, 1.05))
	for i in 3:
		k.box("stone", Vector3(-1.4 + i * 1.4, y - 0.38, Z + 0.35), Vector3(0.08, 0.2, 0.35), B, sl(STONE, 0.95))
	for i in 11:
		k.box("metal", Vector3(-1.75 + i * 0.35, y + 0.45, Z + 1.16), Vector3(0.018, 0.45, 0.018), B, Color(0.14, 0.14, 0.15), 15)
	k.box("metal", Vector3(0, y + 0.92, Z + 1.16), Vector3(1.78, 0.03, 0.04), B, Color(0.14, 0.14, 0.15))
	for sx in [-1.0, 1.0]:
		k.box("metal", Vector3(sx * 1.76, y + 0.92, Z + 0.62), Vector3(0.03, 0.03, 0.56), B, Color(0.14, 0.14, 0.15))
		for i in 4:
			k.box("metal", Vector3(sx * 1.76, y + 0.45, Z + 0.15 + i * 0.3), Vector3(0.018, 0.45, 0.018), B, Color(0.14, 0.14, 0.15), 15)
	var fcol: Color = FLOWERS[r.randi() % FLOWERS.size()]
	for i in 5:
		var p := Vector3(-1.4 + i * 0.7, y + 1.0, Z + 1.12)
		k.box("flower", p, Vector3(0.18, 0.1, 0.12), B, Color(0.24, 0.46, 0.2))
		k.box("flower", p + Vector3(0, 0.12, 0), Vector3(0.08, 0.06, 0.08), B, fcol)
	# porte-fenêtre
	var c := Vector3(0, y + 1.15, Z + 0.02)
	k.box("glass", c, Vector3(0.6, 1.05, 0.02), B, Color.WHITE, 1)
	k.box("wood", c + Vector3(0, 1.12, 0.04), Vector3(0.72, 0.07, 0.07), B, sl(WOOD))
	for sx in [-1.0, 0.0, 1.0]:
		k.box("wood", c + Vector3(sx * 0.62, 0, 0.04), Vector3(0.05, 1.05, 0.05), B, sl(WOOD), 1 + 4 + 8)

func _dormer(k: Kit, Z: float, wh: float, rh: float):
	var B := _fb(Vector3(0, 0, 1))
	var zd := Z * 0.42; var yb := wh + rh * 0.05
	var hh := rh * 0.72
	k.box("plaster", Vector3(0, yb + hh * 0.5, zd), Vector3(1.1, hh * 0.5, 0.9), B, sl(WALL), 1 + 4 + 8)
	var top := yb + hh
	for s in [-1.0, 1.0]:
		var e0 := Vector3(s * 1.35, top - 0.1, zd + 1.1); var e1 := Vector3(s * 1.35, top - 0.1, zd - 1.2)
		var r0 := Vector3(0, top + 0.85, zd + 1.1); var r1 := Vector3(0, top + 0.85, zd - 1.2)
		if s > 0: k.quad("roof", e0, e1, r1, r0, sl(ROOF))
		else: k.quad("roof", e1, e0, r0, r1, sl(ROOF))
	k.tri("plaster", Vector3(-1.1, top, zd + 0.9), Vector3(1.1, top, zd + 0.9), Vector3(0, top + 0.78, zd + 0.9), sl(WALL))
	var c := Vector3(0, yb + 0.35 + 0.5, zd + 0.91)
	k.box("glass", c, Vector3(0.45, 0.5, 0.02), B, Color.WHITE, 1)
	k.box("wood", c + Vector3(0, 0.56, 0.03), Vector3(0.55, 0.06, 0.06), B, sl(WOOD))
	k.box("wood", c - Vector3(0, 0.56, -0.05), Vector3(0.58, 0.06, 0.1), B, sl(WOOD))

func _tower(k: Kit, X: float, Z: float, wh: float, fl: int, lod: int, r: RandomNumberGenerator):
	var cx := X - 0.2; var cz := Z - 0.2
	var th := wh + 1.5
	var seg := 10 if lod == 1 else 16
	k.cyl("stone", Vector3(cx, -1.4, cz), Vector3(cx, Y0, cz), 1.85, 1.85, seg, sl(STONE), true)
	k.cyl("plaster", Vector3(cx, Y0, cz), Vector3(cx, th, cz), 1.7, 1.7, seg, sl(WALL), false)
	k.cyl("wood", Vector3(cx, th, cz), Vector3(cx, th + 0.25, cz), 1.95, 1.95, seg, sl(WOOD), true)
	k.cyl("roof", Vector3(cx, th + 0.2, cz), Vector3(cx, th + 4.0, cz), 2.15, 0.02, seg, sl(ROOF), false, true)
	k.cyl("metal", Vector3(cx, th + 3.9, cz), Vector3(cx, th + 4.6, cz), 0.04, 0.02, 4, Color(0.95, 0.78, 0.3), false)
	for f in fl:
		for a in [PI / 4.0, PI * 0.75, -PI / 4.0]:
			var dir := Vector3(sin(a), 0, cos(a))
			var B := _fb(dir)
			var c := Vector3(cx, Y0 + f * FH + 1.5, cz) + dir * 1.69
			k.box("glass", c, Vector3(0.35, 0.55, 0.02), B, Color.WHITE, 1)
			if lod == 0:
				k.box("stone", c - Vector3(0, 0.6, 0) + dir * 0.08, Vector3(0.45, 0.05, 0.1), B, sl(STONE, 1.1))
				k.box("stone", c + Vector3(0, 0.62, 0) + dir * 0.05, Vector3(0.45, 0.07, 0.07), B, sl(STONE, 1.1))

## ---------- enseignes des boutiques ----------
func build_sign(role: String) -> ArrayMesh:
	var k := Kit.new(SCALES)
	var dark := Color(0.12, 0.12, 0.13)
	# potence en fer forgé fixée au mur (le panneau pend perpendiculairement à la façade, vers +X local)
	k.box("metal", Vector3(0.55, 0.0, 0.0), Vector3(0.55, 0.025, 0.025), Basis.IDENTITY, dark)
	k.box("metal", Vector3(0.3, -0.25, 0.0), Vector3(0.025, 0.33, 0.025), Basis(Vector3(0, 0, 1), -0.75), dark)
	k.box("metal", Vector3(0.02, -0.2, 0.0), Vector3(0.04, 0.25, 0.06), Basis.IDENTITY, dark)
	for x in [0.3, 0.85]:
		k.box("metal", Vector3(x, -0.1, 0.0), Vector3(0.012, 0.1, 0.012), Basis.IDENTITY, dark)
	var bc := Color(0.55, 0.36, 0.2)
	k.box("wood", Vector3(0.58, -0.55, 0.0), Vector3(0.36, 0.34, 0.035), Basis.IDENTITY, bc)
	k.box("wood", Vector3(0.58, -0.55, 0.0), Vector3(0.39, 0.37, 0.025), Basis.IDENTITY, bc.darkened(0.35))
	# emblème peint des deux côtés
	var cc := Color(0.95, 0.8, 0.35)
	for s in [-1.0, 1.0]:
		var z = s * 0.045
		match role:
			"taverne":
				k.box("paint", Vector3(0.55, -0.58, z), Vector3(0.12, 0.15, 0.01), Basis.IDENTITY, Color(0.85, 0.6, 0.2))
				k.box("paint", Vector3(0.55, -0.4, z), Vector3(0.13, 0.04, 0.012), Basis.IDENTITY, Color(0.98, 0.96, 0.9))
				k.box("paint", Vector3(0.71, -0.56, z), Vector3(0.04, 0.09, 0.01), Basis.IDENTITY, Color(0.85, 0.6, 0.2))
			"epicerie":
				k.box("paint", Vector3(0.58, -0.6, z), Vector3(0.2, 0.09, 0.01), Basis(Vector3(0, 0, 1), 0.2), Color(0.86, 0.62, 0.3))
				k.box("paint", Vector3(0.46, -0.44, z), Vector3(0.06, 0.06, 0.012), Basis.IDENTITY, Color(0.85, 0.2, 0.2))
				k.box("paint", Vector3(0.68, -0.44, z), Vector3(0.06, 0.06, 0.012), Basis.IDENTITY, Color(0.4, 0.75, 0.25))
			"tailleur":
				k.box("paint", Vector3(0.52, -0.55, z), Vector3(0.02, 0.2, 0.01), Basis(Vector3(0, 0, 1), 0.5), Color(0.85, 0.85, 0.9))
				k.box("paint", Vector3(0.64, -0.55, z), Vector3(0.02, 0.2, 0.01), Basis(Vector3(0, 0, 1), -0.5), Color(0.85, 0.85, 0.9))
				k.box("paint", Vector3(0.58, -0.72, z), Vector3(0.16, 0.03, 0.01), Basis.IDENTITY, Color(0.7, 0.2, 0.5))
			"boutique":
				k.box("paint", Vector3(0.58, -0.6, z), Vector3(0.16, 0.13, 0.01), Basis.IDENTITY, Color(0.55, 0.35, 0.65))
				k.box("paint", Vector3(0.58, -0.43, z), Vector3(0.08, 0.04, 0.012), Basis.IDENTITY, cc)
			"armurerie":
				k.box("paint", Vector3(0.58, -0.55, z), Vector3(0.025, 0.24, 0.01), Basis(Vector3(0, 0, 1), 0.78), Color(0.82, 0.84, 0.88))
				k.box("paint", Vector3(0.58, -0.55, z), Vector3(0.025, 0.24, 0.01), Basis(Vector3(0, 0, 1), -0.78), Color(0.82, 0.84, 0.88))
				k.box("paint", Vector3(0.58, -0.55, z * 1.2), Vector3(0.09, 0.09, 0.01), Basis.IDENTITY, Color(0.7, 0.2, 0.18))
	return k.commit_mesh(mats)

## ---------- pose de toutes les maisons ----------
func build(quality: int) -> void:
	hi_range = [140.0, 190.0, 240.0, 320.0][clampi(quality, 0, 3)]
	lo_range = [700.0, 1000.0, 1400.0, 1900.0][clampi(quality, 0, 3)]
	_make_palette()
	_make_mats()
	for sh in WD.d.hsh:
		for v in VARIANTS:
			protos["%s%d" % [sh, v]] = [build_house(sh, v, 0), build_house(sh, v, 1)]
	var sign_mesh := {}
	for role in ROLE_SIGN: sign_mesh[role] = build_sign(role)
	var cells := {}       # Vector3i(cx, cz, proto idx) -> [[Transform3D, Color]]
	var sign_cells := {}
	var keys := protos.keys()
	var hsh: Dictionary = WD.d.hsh
	for hh in WD.d.houses:
		var x: float = hh[0]; var y: float = hh[1]; var z: float = hh[2]; var s: float = hh[3]; var ry: float = hh[4]
		var sh: String = hh[5]; var st: int = int(hh[6]); var role: String = hh[7]
		if not hsh.has(sh): sh = "A"
		var v := absi(hash(Vector2i(int(x * 10), int(z * 10)))) % VARIANTS
		var pk := keys.find("%s%d" % [sh, v])
		var b := Basis(Vector3.UP, ry).scaled(Vector3(s, s, s))
		var t := Transform3D(b, Vector3(x, y, z))
		var seed := float(absi(hash(Vector2(x, z))) % 1000) / 1000.0
		var cd := Color(float(st % WD.d.hs.size()), 0.92 + seed * 0.16, seed, 0.0)
		var key := Vector3i(floori(x / 256.0), floori(z / 256.0), pk)
		if not cells.has(key): cells[key] = []
		cells[key].append([t, cd])
		var dims: Array = hsh[sh]
		var wh := Y0 + float(dims[2]) * FH
		var top := wh + float(dims[3])
		var he := Vector3(float(dims[0]) * 0.5 + 0.12, (top + 1.6) * 0.5, float(dims[1]) * 0.5 + 0.12) * s
		boxes.append([Transform3D(Basis(Vector3.UP, ry), Vector3(x, y + (top - 1.6) * 0.5 * s, z)), he])
		if sh == "D":
			cyls.append([t * Vector3(float(dims[0]) * 0.5 - 0.2, 0, float(dims[1]) * 0.5 - 0.2), 1.9 * s, (wh + 2.0) * s])
		# lanterne de porte (lumière la nuit)
		var nb := maxi(2, floori(float(dims[0]) / 2.6))
		var du := 0.0 if sh == "E" else -float(dims[0]) * 0.5 + (floori(nb / 2.0) + 0.5) * float(dims[0]) / nb
		lamps.append(t * Vector3(du, Y0 + 2.45 + 0.75, float(dims[1]) * 0.5 + 0.34))
		if ROLE_SIGN.has(role):
			var sp := t * Vector3(du + 1.15 * (1.0 if du < 1.0 else -1.0), Y0 + 3.0, float(dims[1]) * 0.5 + 0.02)
			var sb := Basis(Vector3.UP, ry - PI * 0.5)
			var skey := Vector3i(floori(x / 256.0), floori(z / 256.0), ROLE_SIGN.keys().find(role))
			if not sign_cells.has(skey): sign_cells[skey] = []
			sign_cells[skey].append([Transform3D(sb.scaled(Vector3(s, s, s)), sp), Color(0, 1, 0.5, 0)])
	for key in cells:
		var lst: Array = cells[key]
		var pr: Array = protos[keys[key.z]]
		_mmi(pr[0], lst, 0.0, hi_range, true)
		_mmi(pr[1], lst, hi_range - 15.0, lo_range, lo_range < 1200.0)
	for key in sign_cells:
		_mmi(sign_mesh[ROLE_SIGN.keys()[key.z]], sign_cells[key], 0.0, hi_range * 0.7, true)
	print("maisons : ", WD.d.houses.size(), " (", cells.size(), " lots)")

func _mmi(mesh: Mesh, lst: Array, r0: float, r1: float, shadows: bool):
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = mesh
	mm.instance_count = lst.size()
	for i in lst.size():
		mm.set_instance_transform(i, lst[i][0])
		mm.set_instance_custom_data(i, lst[i][1])
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.visibility_range_begin = r0
	mi.visibility_range_end = r1
	mi.visibility_range_begin_margin = 12.0 if r0 > 0.0 else 0.0
	mi.visibility_range_end_margin = 12.0
	mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadows else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
