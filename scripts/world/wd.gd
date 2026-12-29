class_name WD
## Données du nouveau royaume de Fiora : relief tous les 8 m (32,8 km de côté), lieux, régions.
## Repère : x vers l'est, z vers le sud, centre de la carte en (0, 0). La mer est à y = 0.
## La hauteur entre les points est une interpolation bicubique (Catmull-Rom), exactement la même
## que dans le shader du sol : le sol physique et le sol affiché coïncident.

const N := 4097
const STEP := 8.0
const HALF := 16384.0
const WORLD := 32768.0
const SEA := 0.0
const PLAY := Rect2(-16000.0, -16000.0, 32000.0, 32000.0)   # au-delà : courants trop forts

static var relief := PackedByteArray()
static var rug := PackedByteArray()        # amplitude du relief rocheux (2049², 16 m), 255 = 3 m
const RUG_N := 2049
const RUG_M := 3.0
static var hmin := -180.0
static var hscale := 2780.0 / 65535.0
static var routes_img: Image
static var lieux := []
static var regions := []
static var eaux := []
static var loaded := false

static func load_all() -> void:
	if loaded: return
	relief = FileAccess.get_file_as_bytes("res://assets/monde/relief.r16")
	rug = FileAccess.get_file_as_bytes("res://assets/monde/rugosite.u8")
	# carte des routes (même texture que les shaders) : le relief rocheux s'efface sur les routes
	var rt: Texture2D = load("res://assets/monde/routes.png")
	if rt and DisplayServer.get_name() != "headless": routes_img = rt.get_image()
	if routes_img and routes_img.is_compressed(): routes_img.decompress()
	var j: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/monde/relief.json"))
	hmin = j.hmin
	hscale = (float(j.hmax) - float(j.hmin)) / 65535.0
	var l: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/monde/lieux.json"))
	lieux = l.lieux; regions = l.regions; eaux = l.eaux
	loaded = true

## hauteur au point de grille (i, j), bornée aux bords
static func hs(i: int, j: int) -> float:
	i = clampi(i, 0, N - 1); j = clampi(j, 0, N - 1)
	return hmin + relief.decode_u16((j * N + i) * 2) * hscale

static func _cub(a: float, b: float, c: float, d: float, t: float) -> float:
	return b + 0.5 * t * (c - a + t * (2.0 * a - 5.0 * b + 4.0 * c - d + t * (3.0 * (b - c) + d - a)))

## bruit de valeur (même calcul entier que le shader du sol)
static func _hash(ix: int, iz: int) -> float:
	var hh := ((ix & 0xFFFFFFFF) * 374761393 + (iz & 0xFFFFFFFF) * 668265263) & 0xFFFFFFFF
	hh = ((hh ^ (hh >> 13)) * 1274126177) & 0xFFFFFFFF
	hh = hh ^ (hh >> 16)
	return float(hh & 65535) / 32767.5 - 1.0

static func _vn(x: float, z: float) -> float:
	var ix := floori(x); var iz := floori(z)
	var fx := x - ix; var fz := z - iz
	var ux := fx * fx * (3.0 - 2.0 * fx); var uz := fz * fz * (3.0 - 2.0 * fz)
	var a := _hash(ix, iz); var b := _hash(ix + 1, iz); var c := _hash(ix, iz + 1); var d := _hash(ix + 1, iz + 1)
	return lerpf(lerpf(a, b, ux), lerpf(c, d, ux), uz)

## relief rocheux ajouté sur les pentes raides (rochers, ressauts, ravines)
static func rock_amp(x: float, z: float) -> float:
	if rug.is_empty(): return 0.0
	var fx := (x + HALF) / 16.0; var fz := (z + HALF) / 16.0
	var ix := clampi(floori(fx), 0, RUG_N - 2); var iz := clampi(floori(fz), 0, RUG_N - 2)
	var tx := clampf(fx - ix, 0.0, 1.0); var tz := clampf(fz - iz, 0.0, 1.0)
	var o := iz * RUG_N + ix
	var a := rug[o] / 255.0; var b := rug[o + 1] / 255.0; var c := rug[o + RUG_N] / 255.0; var d := rug[o + RUG_N + 1] / 255.0
	var amp := lerpf(lerpf(a, b, tx), lerpf(c, d, tx), tz) * RUG_M
	if amp > 0.001 and routes_img:
		var r := route_at(x, z)
		if r.w > 0.5:
			var k := smoothstep(r.z + 0.5, r.z + 5.0, Vector2(r.x, r.y).length())
			amp *= lerpf(0.35, 1.0, k) if r.w > 2.5 else k
	return amp

## route la plus proche (comme route_at dans les shaders) : x, y = décalage vers l'axe (m), z = demi-largeur, w = revêtement
static func route_at(x: float, z: float) -> Vector4:
	if routes_img == null: return Vector4.ZERO
	var gx := (x + HALF) / STEP; var gz := (z + HALF) / STEP
	var ix := clampi(floori(gx), 0, N - 2); var iz := clampi(floori(gz), 0, N - 2)
	var tx := clampf(gx - ix, 0.0, 1.0); var tz := clampf(gz - iz, 0.0, 1.0)
	var c := routes_img.get_pixel(ix, iz).lerp(routes_img.get_pixel(ix + 1, iz), tx).lerp(
		routes_img.get_pixel(ix, iz + 1).lerp(routes_img.get_pixel(ix + 1, iz + 1), tx), tz)
	var m := routes_img.get_pixel(clampi(roundi(gx), 0, N - 1), clampi(roundi(gz), 0, N - 1)).a * 255.0
	return Vector4((c.r * 255.0 - 127.5) * 0.125, (c.g * 255.0 - 127.5) * 0.125, c.b * 8.0, floorf((m - 15.0) / 40.0 + 0.5))

static func rock_detail(x: float, z: float) -> float:
	return 0.65 * _vn(x / 13.0, z / 13.0) + 0.35 * (1.0 - 2.0 * absf(_vn(x / 4.5 + 37.0, z / 4.5 + 37.0)))

## hauteur du sol (sans l'eau)
static func h0(x: float, z: float) -> float:
	var amp := rock_amp(x, z)
	var base := h_lisse(x, z)
	if amp > 0.001: base += amp * rock_detail(x, z)
	return base

## relief lissé seul (bicubique des points tous les 8 m)
static func h_lisse(x: float, z: float) -> float:
	var fx := (x + HALF) / STEP; var fz := (z + HALF) / STEP
	var ix := floori(fx); var iz := floori(fz)
	var tx := fx - ix; var tz := fz - iz
	var r0 := _cub(hs(ix - 1, iz - 1), hs(ix, iz - 1), hs(ix + 1, iz - 1), hs(ix + 2, iz - 1), tx)
	var r1 := _cub(hs(ix - 1, iz), hs(ix, iz), hs(ix + 1, iz), hs(ix + 2, iz), tx)
	var r2 := _cub(hs(ix - 1, iz + 1), hs(ix, iz + 1), hs(ix + 1, iz + 1), hs(ix + 2, iz + 1), tx)
	var r3 := _cub(hs(ix - 1, iz + 2), hs(ix, iz + 2), hs(ix + 1, iz + 2), hs(ix + 2, iz + 2), tx)
	return _cub(r0, r1, r2, r3, tz)

## hauteur où l'on marche (plus tard : ponts, quais…)
static func h(x: float, z: float) -> float:
	return h0(x, z)

static func normal(x: float, z: float) -> Vector3:
	var e := 2.0
	return Vector3(h0(x - e, z) - h0(x + e, z), 2.0 * e, h0(x, z - e) - h0(x, z + e)).normalized()

static func lieu(id: String) -> Dictionary:
	for l in lieux:
		if l.id == id: return l
	return {}

## région la plus proche (nom et niveaux), pour l'affichage
static func region_at(x: float, z: float) -> Dictionary:
	var best := {}; var bd := 1e18
	for r in regions:
		var d := Vector2(r.x - x, r.z - z).length_squared()
		if d < bd: bd = d; best = r
	return best

static func lieu_proche(x: float, z: float, maxd := 900.0) -> Dictionary:
	var best := {}; var bd := maxd * maxd
	for l in lieux:
		var d := Vector2(l.x - x, l.z - z).length_squared()
		if d < bd: bd = d; best = l
	return best
