class_name WD
## Données du monde de la 1.5.0 (relief, sols, villes, maisons, habitants, quais…), chargées une seule fois.

const X0 := -12400.0
const Z0 := -8800.0
const STEP := 4.0
const W := 4100
const H := 4450
const SEA := -0.55                     # niveau de l'eau : mer, fleuves, lacs et canaux
const PLAY := Rect2(-12150.0, -8550.0, 15900.0, 17300.0)   # zone où l'on peut aller
const CORE := Rect2(-2096.0, -1054.0, 2006.0, 2108.0)      # cœur de Fiora (végétation d'origine)
enum Sol { EAU, HERBE, CHEMIN, PAVES, SABLE, ROCHE, NEIGE, EDOLAS }

static var relief := PackedByteArray()
static var sol := PackedByteArray()     # type de sol tous les 8 m
static var route := PackedByteArray()   # distance au chemin le plus proche (quarts de mètre), tous les 8 m
static var regions := PackedByteArray() # région tous les 16 m
static var d := {}                      # monde.json
static var towns := []
static var town_by_id := {}
static var loaded := false

static func load_all() -> void:
	if loaded: return
	relief = FileAccess.get_file_as_bytes("res://assets/world/relief16.bin")
	sol = FileAccess.get_file_as_bytes("res://assets/world/sol8.bin")
	route = FileAccess.get_file_as_bytes("res://assets/world/route8.bin")
	regions = FileAccess.get_file_as_bytes("res://assets/world/region16.bin")
	d = JSON.parse_string(FileAccess.get_file_as_string("res://assets/world/monde.json"))
	towns = d.towns
	for t in towns: town_by_id[t.id] = t
	_build_seg_grid()
	if FileAccess.file_exists("res://assets/world/ponts.json"):
		ponts = JSON.parse_string(FileAccess.get_file_as_string("res://assets/world/ponts.json"))
		for p in ponts: _pont_prep(p)
	loaded = true

## ---------- distance exacte aux chemins (herbe, arbres) ----------
static var seg_grid := {}      # Vector2i (cases de 64 m) -> [[ax, az, bx, bz], …]

static func _build_seg_grid() -> void:
	for r in d.roads:
		for i in (r as Array).size() - 1:
			var a := Vector2(r[i][0], r[i][1]); var b := Vector2(r[i + 1][0], r[i + 1][1])
			var lo := a.min(b) - Vector2(10, 10); var hi := a.max(b) + Vector2(10, 10)
			for cx in range(floori(lo.x / 64.0), floori(hi.x / 64.0) + 1):
				for cz in range(floori(lo.y / 64.0), floori(hi.y / 64.0) + 1):
					var k := Vector2i(cx, cz)
					if not seg_grid.has(k): seg_grid[k] = []
					seg_grid[k].append([a, b])

static func road_dist_exact(x: float, z: float, maxd := 10.0) -> float:
	var segs = seg_grid.get(Vector2i(floori(x / 64.0), floori(z / 64.0)), null)
	if segs == null: return maxd
	var p := Vector2(x, z); var best := maxd
	for sg in segs:
		var a: Vector2 = sg[0]; var b: Vector2 = sg[1]
		var ab := b - a; var L2 := ab.length_squared()
		var t := clampf((p - a).dot(ab) / maxf(L2, 0.0001), 0.0, 1.0)
		best = minf(best, p.distance_to(a + ab * t))
	return best

## ---------- petits ponts (rues et chemins au-dessus de l'eau) ----------
static var ponts := []

static func _pont_prep(p: Dictionary) -> void:
	var a := Vector2(p.a[0], p.a[1]); var b := Vector2(p.b[0], p.b[1])
	p.A = a; p.B = b; p.L = a.distance_to(b); p.U = (b - a) / maxf(p.L, 0.01)
	var y0: float = p.y0; var y1: float = p.y1; var eau: float = p.eau
	if p.type == "pierre":
		var rise := clampf(p.L * 0.1, 0.55, 1.6)
		rise = maxf(rise, eau + 0.75 - ((y0 + y1) * 0.5 + 0.08))
		p.rise = rise
	else:
		p.flat = maxf(maxf(y0, y1) + 0.1, eau + 0.9)
		p.ramp = minf(0.3, 3.5 / maxf(p.L, 1.0))
	var lo := a.min(b) - Vector2.ONE * (float(p.w) + 1.0); var hi := a.max(b) + Vector2.ONE * (float(p.w) + 1.0)
	p.box = Rect2(lo, hi - lo)

## hauteur du tablier au point t (0 -> 1) du pont
static func pont_deck(p: Dictionary, t: float) -> float:
	var y0: float = p.y0; var y1: float = p.y1
	if p.type == "pierre":
		return lerpf(y0, y1, t) + 0.08 + float(p.rise) * sin(PI * clampf(t, 0.0, 1.0))
	var r: float = p.ramp
	var f: float = p.flat
	if t < r: return lerpf(y0 + 0.08, f, smoothstep(0.0, r, t))
	if t > 1.0 - r: return lerpf(y1 + 0.08, f, smoothstep(0.0, r, 1.0 - t))
	return f

## tablier d'un pont sous (x, z), ou -INF
static func pont_h(x: float, z: float) -> float:
	var q := Vector2(x, z)
	for p in ponts:
		if not (p.box as Rect2).has_point(q): continue
		var rel: Vector2 = q - (p.A as Vector2)
		var t: float = rel.dot(p.U) / float(p.L)
		if t < 0.0 or t > 1.0: continue
		var lat := absf(rel.dot(Vector2(-p.U.y, p.U.x)))
		if lat <= float(p.w) * 0.5 + 0.1: return pont_deck(p, t)
	return -INF

## ---------- relief ----------
static func hs(i: int, j: int) -> float:
	i = clampi(i, 0, W - 1); j = clampi(j, 0, H - 1)
	return relief.decode_u16((j * W + i) << 1) * 0.05 - 60.0

## hauteur du sol naturel (interpolée comme le maillage)
static func h0(x: float, z: float) -> float:
	var fx := (x - X0) / STEP; var fz := (z - Z0) / STEP
	var i := floori(fx); var j := floori(fz)
	var tx := fx - i; var tz := fz - j
	var a := hs(i, j); var b := hs(i + 1, j); var c := hs(i, j + 1); var e := hs(i + 1, j + 1)
	if tx + tz <= 1.0:
		return a + (b - a) * tx + (c - a) * tz
	return e + (c - e) * (1.0 - tx) + (b - e) * (1.0 - tz)

## hauteur où l'on marche : sol, ou tablier des quais et passerelles
static func h(x: float, z: float) -> float:
	var g := h0(x, z)
	if g < 0.8:
		for w in d.walks:
			var dx: float = w[2] - w[0]; var dz: float = w[3] - w[1]
			var L := dx * dx + dz * dz
			var t := clampf(((x - w[0]) * dx + (z - w[1]) * dz) / maxf(L, 0.001), 0.0, 1.0)
			if Vector2(x - w[0] - dx * t, z - w[1] - dz * t).length() < float(w[4]):
				g = maxf(g, float(w[5]))
	if not ponts.is_empty():
		g = maxf(g, pont_h(x, z))
	return g

static func normal(x: float, z: float) -> Vector3:
	var e := 2.0
	return Vector3(h0(x - e, z) - h0(x + e, z), 2.0 * e, h0(x, z - e) - h0(x, z + e)).normalized()

static func is_water(x: float, z: float) -> bool:
	return h(x, z) < SEA - 0.05

## ---------- sols, routes, régions ----------
static func sol_at(x: float, z: float) -> int:
	var i := clampi(int((x - X0) / 8.0), 0, 2049); var j := clampi(int((z - Z0) / 8.0), 0, 2224)
	return sol[j * 2050 + i]

static func road_dist(x: float, z: float) -> float:
	var fx := (x - X0) / 8.0 - 0.5; var fz := (z - Z0) / 8.0 - 0.5
	var i := clampi(floori(fx), 0, 2048); var j := clampi(floori(fz), 0, 2223)
	var tx := clampf(fx - i, 0.0, 1.0); var tz := clampf(fz - j, 0.0, 1.0)
	var o := j * 2050 + i
	var a := lerpf(route[o], route[o + 1], tx); var b := lerpf(route[o + 2050], route[o + 2051], tx)
	return lerpf(a, b, tz) * 0.25

static func region_at(x: float, z: float) -> String:
	var i := clampi(int((x - X0) / 16.0), 0, 1024); var j := clampi(int((z - Z0) / 16.0), 0, 1112)
	return d.regions[regions[j * 1025 + i]]

static func town_at(x: float, z: float, margin := 0.0) -> Dictionary:
	for t in towns:
		var dx: float = x - t.x; var dz: float = z - t.z
		var r: float = t.r + margin
		if absf(dx) < r and absf(dz) < r and dx * dx + dz * dz < r * r: return t
	return {}

## nom du lieu affiché en haut de l'écran
static func place_name(x: float, z: float) -> String:
	var t := town_at(x, z, 18.0)
	if not t.is_empty(): return t.n
	var r := region_at(x, z)
	if d.zones.has(r): return d.zones[r].n
	if town_by_id.has(r): return town_by_id[r].n
	match r:
		"ocean": return "Grand Océan de l'Ouest"
		"iles", "archipel": return "Archipel de l'Ouest"
		"edolas": return "Edoria"
	return "Terres de Fiora"
