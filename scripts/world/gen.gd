class_name Gen
## Plan du monde : relief, fleuve, rues de Magnélia, parcelles. Données pures (aucun nœud).

const HALF := 512.0
const RES := 2.0
const N := 513                       # échantillons par côté (2 m)
const MASK := 512                    # carte des sols (2 m par pixel)
const TC := Vector2(40.0, -10.0)     # centre de la ville
const GROUND := 3.0                  # hauteur des rues
const SEED := 4217

var n1 := FastNoiseLite.new()
var n2 := FastNoiseLite.new()
var n3 := FastNoiseLite.new()
var H := PackedFloat32Array()
var mask: Image                      # R pavés, G terre, B sable, A prairie fleurie
var roads := []                      # {pts:PackedVector2Array, w:float, kind:String}
var reserved := []                   # Rect2 interdits aux maisons
var houses := []                     # {pos:Vector2, size:Vector2, rot:float, floors:int, style:int, seed:int, face:Vector2}
var lamps := []                      # Vector3
var town_trees := []                 # Vector3
var bridges := []                    # {z:float, kind:String, w:float}
var plaza := Rect2(70, -38, 64, 58)
var cathedral := {"pos": Vector2(-96, -52), "size": Vector2(42, 18)}
var guild := {"pos": Vector2(154, -9), "size": Vector2(20, 28)}
var rng := RandomNumberGenerator.new()

func _init():
	rng.seed = SEED
	n1.seed = SEED; n1.frequency = 0.0032; n1.fractal_octaves = 5; n1.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	n2.seed = SEED + 1; n2.frequency = 0.021; n2.fractal_octaves = 3
	n3.seed = SEED + 2; n3.frequency = 0.0065; n3.fractal_octaves = 3

## ---------------- fleuve ----------------
static func river_x(z: float) -> float:
	return 26.0 * sin(z * 0.0068 + 0.4) + 14.0 * sin(z * 0.017 + 2.0)

static func river_dir(z: float) -> Vector2:
	var dx := 26.0 * 0.0068 * cos(z * 0.0068 + 0.4) + 14.0 * 0.017 * cos(z * 0.017 + 2.0)
	return Vector2(dx, 1.0).normalized()

func river_w(z: float) -> float:
	var tf := town_f(river_x(z), z)
	return lerpf(11.0 + 4.0 * sin(z * 0.011) + 2.0 * n2.get_noise_1d(z * 0.3), 12.0, smoothstep(0.0, 0.6, tf))

func town_f(x: float, z: float) -> float:
	return 1.0 - smoothstep(205.0, 290.0, Vector2(x, z).distance_to(TC))

## ---------------- relief ----------------
func raw_h(x: float, z: float) -> float:
	var rx := river_x(z)
	var d := absf(x - rx)
	var w := river_w(z)
	var tf := town_f(x, z)
	var hills := n1.get_noise_2d(x, z) * 0.5 + 0.5
	var valley := smoothstep(w + 8.0, w + 200.0, d)
	var land := 2.4 + 0.012 * maxf(d - w, 0.0) + hills * hills * 46.0 * valley + n2.get_noise_2d(x, z) * 0.8 * valley
	var e := maxf(absf(x), absf(z))
	var edge := smoothstep(300.0, 505.0, e)
	var open := smoothstep(w + 30.0, w + 190.0, d)
	var ridge := 1.0 - absf(n1.get_noise_2d(x * 1.7 + 900.0, z * 1.7))
	land += edge * edge * (55.0 + 70.0 * ridge * ridge) * open
	land += (hills * 22.0 + ridge * 10.0) * smoothstep(120.0, 330.0, d) * (1.0 - tf)
	var town := GROUND + 0.004 * maxf(d - w, 0.0) + n2.get_noise_2d(x, z) * 0.12
	land = lerpf(land, town, tf)
	var q := clampf(d / w, 0.0, 1.0)
	var bed := -2.5 + 1.3 * q * q
	var bank := lerpf(10.0, 0.9, tf)
	var r := smoothstep(w - 0.6, w + bank, d)
	return lerpf(bed, land, r)

func build_heights():
	H.resize(N * N)
	for j in N:
		var z := -HALF + j * RES
		for i in N:
			H[j * N + i] = raw_h(-HALF + i * RES, z)

func h(x: float, z: float) -> float:
	var fx := clampf((x + HALF) / RES, 0.0, N - 1.001)
	var fz := clampf((z + HALF) / RES, 0.0, N - 1.001)
	var i := int(fx); var j := int(fz)
	var tx := fx - i; var tz := fz - j
	var a := H[j * N + i]; var b := H[j * N + i + 1]; var c := H[(j + 1) * N + i]; var d := H[(j + 1) * N + i + 1]
	return lerpf(lerpf(a, b, tx), lerpf(c, d, tx), tz)

func normal(x: float, z: float) -> Vector3:
	var e := 1.5
	return Vector3(h(x - e, z) - h(x + e, z), 2.0 * e, h(x, z - e) - h(x, z + e)).normalized()

## ---------------- rues ----------------
func add_road(pts: Array, w: float, kind := "cobble", side := 0, houses_ok := true):
	roads.append({"pts": PackedVector2Array(pts), "w": w, "kind": kind, "side": side, "houses": houses_ok})

func layout():
	# grand axe est-ouest, franchit le fleuve par le Grand Pont
	add_road([Vector2(-240, 2), Vector2(-120, 0), Vector2(0, 0), Vector2(70, -2)], 9.0)
	add_road([Vector2(134, -6), Vector2(250, -2)], 8.0)
	# rues est
	add_road([Vector2(42, -118), Vector2(140, -116), Vector2(250, -108)], 7.0)
	add_road([Vector2(42, 80), Vector2(150, 82), Vector2(250, 76)], 7.0)
	add_road([Vector2(192, -175), Vector2(190, -60), Vector2(192, 60), Vector2(188, 160)], 7.0)
	add_road([Vector2(102, -116), Vector2(102, -38)], 6.0)
	add_road([Vector2(102, 20), Vector2(102, 80)], 6.0)
	add_road([Vector2(240, -150), Vector2(242, 140)], 6.0)
	# rues ouest
	add_road([Vector2(-210, -118), Vector2(-100, -116), Vector2(-24, -116)], 7.0)
	add_road([Vector2(-210, 82), Vector2(-100, 80), Vector2(-4, 80)], 7.0)
	add_road([Vector2(-150, -180), Vector2(-148, -60), Vector2(-150, 60), Vector2(-146, 170)], 7.0)
	add_road([Vector2(-60, -116), Vector2(-62, -76)], 6.0)
	add_road([Vector2(-52, 0), Vector2(-50, 80)], 6.0)
	add_road([Vector2(-210, -170), Vector2(-208, 160)], 6.0)
	# tour de la place (maisons tournées vers la place)
	var P := plaza
	add_road([P.position, P.position + Vector2(P.size.x, 0)], 2.0, "cobble", -1)
	add_road([P.position + Vector2(0, P.size.y), P.end], 2.0, "cobble", 1)
	# quais : promenades le long du fleuve (gérées à part pour le pavage)
	# chemins de campagne
	add_road([Vector2(-240, 2), Vector2(-320, 14), Vector2(-420, 40), Vector2(-512, 30)], 5.0, "dirt", 0, false)
	add_road([Vector2(250, -2), Vector2(330, -20), Vector2(420, -60), Vector2(512, -50)], 5.0, "dirt", 0, false)
	add_road([Vector2(-150, -180), Vector2(-170, -280), Vector2(-150, -400), Vector2(-190, -512)], 4.5, "dirt", 0, false)
	add_road([Vector2(188, 160), Vector2(220, 260), Vector2(200, 380), Vector2(240, 512)], 4.5, "dirt", 0, false)
	add_road([Vector2(-146, 170), Vector2(-120, 260), Vector2(-60, 340), Vector2(-20, 512)], 4.0, "dirt", 0, false)
	bridges = [
		{"z": 0.0, "kind": "grand", "w": 9.0},
		{"z": -116.0, "kind": "pierre", "w": 5.0},
		{"z": 80.0, "kind": "bois", "w": 4.5},
	]
	reserved.append(plaza.grow(1.0))
	var cp: Vector2 = cathedral.pos; var cs: Vector2 = cathedral.size
	reserved.append(Rect2(cp - cs * 0.5, cs).grow(3.0))
	reserved.append(Rect2(cp + Vector2(cs.x * 0.5, -16), Vector2(28, 32)))  # parvis
	var gp: Vector2 = guild.pos; var gs: Vector2 = guild.size
	reserved.append(Rect2(gp - gs * 0.5, gs).grow(2.0))
	_place_houses()
	_place_lamps()
	_place_town_trees()

static func seg_dist(p: Vector2, a: Vector2, b: Vector2) -> float:
	var ab := b - a
	var t := clampf((p - a).dot(ab) / maxf(ab.length_squared(), 0.0001), 0.0, 1.0)
	return p.distance_to(a + ab * t)

func road_dist(p: Vector2, kind := "") -> float:
	var best := 1e9
	for r in roads:
		if kind != "" and r.kind != kind: continue
		var pts: PackedVector2Array = r.pts
		for k in pts.size() - 1:
			best = minf(best, seg_dist(p, pts[k], pts[k + 1]) - r.w * 0.5)
	return best

func near_river(p: Vector2, margin: float) -> bool:
	return absf(p.x - river_x(p.y)) < river_w(p.y) + margin

func _house_ok(c: Vector2, size: Vector2, rot: float) -> bool:
	var corners := []
	var ax := Vector2(cos(rot), -sin(rot)); var az := Vector2(sin(rot), cos(rot))
	for sx in [-1, 1]:
		for sz in [-1, 1]:
			corners.append(c + ax * size.x * 0.5 * sx + az * size.y * 0.5 * sz)
	corners.append(c)
	for p in corners:
		if town_f(p.x, p.y) < 0.85: return false
		if near_river(p, 8.5): return false
		if road_dist(p) < 0.4: return false
		for r in reserved:
			if (r as Rect2).has_point(p): return false
	for o in houses:
		var dd: Vector2 = o.pos - c
		var rr: float = (o.size.length() + size.length()) * 0.5
		if dd.length() < rr * 0.98:
			# test plus fin : séparation sur les axes locaux
			var la := absf(dd.dot(ax)); var lb := absf(dd.dot(az))
			var oax := Vector2(cos(o.rot), -sin(o.rot)); var oaz := Vector2(sin(o.rot), cos(o.rot))
			var oa: float = absf(oax.dot(ax)) * o.size.x * 0.5 + absf(oaz.dot(ax)) * o.size.y * 0.5
			var ob: float = absf(oax.dot(az)) * o.size.x * 0.5 + absf(oaz.dot(az)) * o.size.y * 0.5
			if la < size.x * 0.5 + oa + 0.15 and lb < size.y * 0.5 + ob + 0.15: return false
	return true

func _place_houses():
	for r in roads:
		if not r.houses: continue
		var pts: PackedVector2Array = r.pts
		for k in pts.size() - 1:
			var a: Vector2 = pts[k]; var b: Vector2 = pts[k + 1]
			var dir := (b - a).normalized(); var L := a.distance_to(b)
			var nrm := Vector2(-dir.y, dir.x)
			for side in [-1, 1]:
				if r.side != 0 and side != r.side: continue
				var t := rng.randf_range(0.0, 3.0)
				while t < L:
					var wid := rng.randf_range(7.0, 12.5)
					var dep := rng.randf_range(9.0, 13.0)
					if t + wid > L + 2.0: break
					var along := a + dir * (t + wid * 0.5)
					var off: float = r.w * 0.5 + 0.7 + dep * 0.5
					var c: Vector2 = along + nrm * side * off
					# la façade regarde la rue : axe local z vers la rue
					var face: Vector2 = -nrm * side
					var rot := atan2(face.x, face.y)
					# taille : x = largeur le long de la rue, y = profondeur
					if _house_ok(c, Vector2(wid, dep), rot):
						var fl := 2 + int(rng.randf() < 0.55) + int(rng.randf() < 0.18)
						if Vector2(c).distance_to(plaza.get_center()) < 70.0: fl = maxi(fl, 3)
						houses.append({"pos": c, "size": Vector2(wid, dep), "rot": rot, "floors": fl,
							"style": rng.randi() % 4, "seed": rng.randi(), "face": face})
					t += wid + rng.randf_range(0.0, 0.8) * float(rng.randf() < 0.3) * 3.0
	# quais : rangées de maisons tournées vers le fleuve
	for bank in [-1, 1]:
		var z := -205.0
		while z < 205.0:
			var wid := rng.randf_range(7.5, 11.0)
			var dep := rng.randf_range(9.0, 12.0)
			var zc := z + wid * 0.5
			var skip := false
			for br in bridges:
				if absf(zc - br.z) < br.w * 0.5 + wid * 0.5 + 3.0: skip = true
			if not skip:
				var rx := river_x(zc); var w := river_w(zc)
				var dirv := river_dir(zc)
				var nrm := Vector2(dirv.y, -dirv.x) * -1.0  # vers +x
				var c: Vector2 = Vector2(rx, zc) + nrm * bank * (w + 8.2 + dep * 0.5)
				var face: Vector2 = -nrm * bank
				var rot := atan2(face.x, face.y)
				if _house_ok(c, Vector2(wid, dep), rot):
					houses.append({"pos": c, "size": Vector2(wid, dep), "rot": rot, "floors": 3 + int(rng.randf() < 0.4),
						"style": rng.randi() % 4, "seed": rng.randi(), "face": face})
			z += wid + 0.05

func _place_lamps():
	for r in roads:
		if r.kind != "cobble" or r.w < 5.0: continue
		var pts: PackedVector2Array = r.pts
		var acc := 0.0; var side := 1.0
		for k in pts.size() - 1:
			var a: Vector2 = pts[k]; var b: Vector2 = pts[k + 1]
			var dir := (b - a).normalized(); var L := a.distance_to(b)
			var nrm := Vector2(-dir.y, dir.x)
			var t := 9.0 - acc
			while t < L:
				var p = a + dir * t + nrm * side * (r.w * 0.5 - 0.5)
				if not near_river(p, 6.0) and town_f(p.x, p.y) > 0.9:
					lamps.append(Vector3(p.x, 0.0, p.y))
				side = -side
				t += 20.0
			acc = fmod(acc + L, 20.0)
	# quais
	for bank in [-1, 1]:
		var z := -200.0
		while z < 200.0:
			var rx := river_x(z); var w := river_w(z)
			var skip := false
			for br in bridges:
				if absf(z - br.z) < 9.0: skip = true
			if not skip: lamps.append(Vector3(rx + bank * (w + 0.2), 0.0, z))
			z += 22.0

func _place_town_trees():
	# tilleuls sur les quais
	for bank in [-1, 1]:
		var z := -196.0
		while z < 196.0:
			var skip := false
			for br in bridges:
				if absf(z - br.z) < 12.0: skip = true
			var rx := river_x(z); var w := river_w(z)
			var p := Vector2(rx + bank * (w + 4.8), z)
			if not skip and road_dist(p) > 0.5: town_trees.append(Vector3(p.x, 0.0, p.y))
			z += 15.0
	# jardins et cours
	var tries := 0
	while tries < 2600 and town_trees.size() < 150:
		tries += 1
		var p := TC + Vector2(rng.randf_range(-240, 240), rng.randf_range(-230, 230))
		if town_f(p.x, p.y) < 0.75 or near_river(p, 9.0) or road_dist(p) < 2.5: continue
		var bad := false
		for r in reserved:
			if (r as Rect2).grow(2.0).has_point(p): bad = true
		for o in houses:
			if (o.pos as Vector2).distance_to(p) < (o.size as Vector2).length() * 0.5 + 2.5: bad = true; break
		if bad: continue
		town_trees.append(Vector3(p.x, 0.0, p.y))
	# coins de la place
	for c in [plaza.position + Vector2(5, 5), plaza.position + Vector2(plaza.size.x - 5, 5), plaza.position + Vector2(5, plaza.size.y - 5), plaza.end - Vector2(5, 5)]:
		town_trees.append(Vector3(c.x, 0.0, c.y))

## ---------------- carte des sols ----------------
func build_mask():
	mask = Image.create(MASK, MASK, false, Image.FORMAT_RGBA8)
	var px := 2.0  # mètres par pixel
	var data := PackedByteArray(); data.resize(MASK * MASK * 4)
	for j in MASK:
		var z := -HALF + (j + 0.5) * px
		var rx := river_x(z); var w := river_w(z)
		for i in MASK:
			var x := -HALF + (i + 0.5) * px
			var d := absf(x - rx)
			var tf := town_f(x, z)
			var o := (j * MASK + i) * 4
			var hh := h(x, z)
			# sable des berges (hors ville)
			var sand := (1.0 - smoothstep(w + 4.0, w + 9.0, d)) * (1.0 - smoothstep(0.3, 0.7, tf)) * (1.0 - smoothstep(2.6, 4.0, hh))
			# quais pavés en ville
			var quay := (1.0 - smoothstep(w + 6.5, w + 7.5, d)) * smoothstep(0.55, 0.75, tf) * float(absf(z) < 214.0)
			var meadow := clampf(n2.get_noise_2d(x * 0.6, z * 0.6) * 1.6 - 0.2, 0.0, 1.0) * (1.0 - tf)
			data[o] = int(clampf(quay, 0.0, 1.0) * 255)
			data[o + 1] = 0
			data[o + 2] = int(clampf(sand, 0.0, 1.0) * 255)
			data[o + 3] = int(meadow * 255)
	# rues : pavés (R) ou terre (G)
	for r in roads:
		var ch := 0 if r.kind == "cobble" else 1
		var pts: PackedVector2Array = r.pts
		var hw: float = r.w * 0.5
		for k in pts.size() - 1:
			var a: Vector2 = pts[k]; var b: Vector2 = pts[k + 1]
			var lo := Vector2(minf(a.x, b.x), minf(a.y, b.y)) - Vector2.ONE * (hw + 3.0)
			var hi := Vector2(maxf(a.x, b.x), maxf(a.y, b.y)) + Vector2.ONE * (hw + 3.0)
			var i0 := clampi(int((lo.x + HALF) / px), 0, MASK - 1); var i1 := clampi(int((hi.x + HALF) / px), 0, MASK - 1)
			var j0 := clampi(int((lo.y + HALF) / px), 0, MASK - 1); var j1 := clampi(int((hi.y + HALF) / px), 0, MASK - 1)
			for j in range(j0, j1 + 1):
				for i in range(i0, i1 + 1):
					var p := Vector2(-HALF + (i + 0.5) * px, -HALF + (j + 0.5) * px)
					var dd := seg_dist(p, a, b)
					var v := 1.0 - smoothstep(hw - 0.6, hw + (0.8 if ch == 0 else 2.2), dd)
					if v <= 0.0: continue
					var o := (j * MASK + i) * 4 + ch
					data[o] = maxi(data[o], int(v * 255))
	# place et parvis
	for rect in [plaza, Rect2(cathedral.pos + Vector2(cathedral.size.x * 0.5, -16), Vector2(28, 32)), Rect2(guild.pos - guild.size * 0.5, guild.size).grow(3.0)]:
		var R: Rect2 = rect
		for j in range(int((R.position.y + HALF) / px), int((R.end.y + HALF) / px) + 1):
			for i in range(int((R.position.x + HALF) / px), int((R.end.x + HALF) / px) + 1):
				if i < 0 or j < 0 or i >= MASK or j >= MASK: continue
				data[(j * MASK + i) * 4] = 255
	# cours pavées autour des maisons
	for hs in houses:
		var c: Vector2 = hs.pos
		var rr: float = (hs.size as Vector2).length() * 0.5 + 2.2
		var ax := Vector2(cos(hs.rot), -sin(hs.rot)); var az := Vector2(sin(hs.rot), cos(hs.rot))
		for j in range(int((c.y - rr + HALF) / px), int((c.y + rr + HALF) / px) + 1):
			for i in range(int((c.x - rr + HALF) / px), int((c.x + rr + HALF) / px) + 1):
				if i < 0 or j < 0 or i >= MASK or j >= MASK: continue
				var p := Vector2(-HALF + (i + 0.5) * px, -HALF + (j + 0.5) * px) - c
				var lx = absf(p.dot(ax)) - hs.size.x * 0.5; var lz = absf(p.dot(az)) - hs.size.y * 0.5
				var dd := maxf(lx, lz)
				var v := 1.0 - smoothstep(0.8, 2.6, dd)
				if v > 0.0:
					var o := (j * MASK + i) * 4
					data[o] = maxi(data[o], int(v * 255))
	mask.set_data(MASK, MASK, false, Image.FORMAT_RGBA8, data)

func mask_at(x: float, z: float) -> Color:
	var i := clampi(int((x + HALF) / 2.0), 0, MASK - 1)
	var j := clampi(int((z + HALF) / 2.0), 0, MASK - 1)
	return mask.get_pixel(i, j)
