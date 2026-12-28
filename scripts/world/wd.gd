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
	loaded = true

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
