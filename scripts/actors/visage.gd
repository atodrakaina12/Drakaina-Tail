class_name Visage
## Les traits du visage d'un personnage VRoid : on déforme le maillage du visage par des champs lisses
## (largeur, mâchoire, menton, joues, nez, écart et hauteur des yeux). Toutes les couches du visage (peau,
## blanc des yeux, iris, cils, sourcils, bouche) suivent le même champ, elles restent donc bien alignées ;
## les expressions (formes VRoid, cibles absolues) sont déplacées de la même façon.

const TRAITS := ["visage_largeur", "machoire", "menton", "joues", "nez", "yeux_ecart", "yeux_hauteur"]
static var _faits := {}          # traits -> visage déformé
static var _reperes := {}        # maillage d'origine -> repères

static func _centre(v: PackedVector3Array, filtre: Callable) -> Vector3:
	var s := Vector3.ZERO; var n := 0
	for p in v:
		if filtre.call(p): s += p; n += 1
	return s / maxf(n, 1)

## repères du visage (repère du modèle, au repos) : yeux, bouche, nez, menton, largeur
static func reperes(m: ArrayMesh) -> Dictionary:
	if _reperes.has(m): return _reperes[m]
	var iris := PackedVector3Array(); var bouche := PackedVector3Array(); var peau := PackedVector3Array()
	for i in m.get_surface_count():
		var nm := String(m.surface_get_material(i).resource_name if m.surface_get_material(i) else m.surface_get_name(i)).to_upper()
		var v: PackedVector3Array = m.surface_get_arrays(i)[Mesh.ARRAY_VERTEX]
		if nm.contains("EYEIRIS"): iris.append_array(v)
		elif nm.contains("FACEMOUTH"): bouche.append_array(v)
		elif nm.contains("FACE_00_SKIN"): peau.append_array(v)
	var r := {}
	r.oeil_g = _centre(iris, func(p): return p.x > 0.0)
	r.oeil_d = _centre(iris, func(p): return p.x < 0.0)
	r.bouche = _centre(bouche, func(_p): return true)
	var yeux_y: float = (r.oeil_g.y + r.oeil_d.y) * 0.5
	var nez: Vector3 = r.bouche; var menton: Vector3 = r.bouche
	for p in peau:
		if absf(p.x) < 0.012 and p.y > r.bouche.y + 0.004 and p.y < yeux_y and p.z > nez.z: nez = p
		if absf(p.x) < 0.015 and p.z > r.bouche.z - 0.05 and p.y < menton.y: menton = p
	r.nez = nez; r.menton = menton
	var bb := AABB(peau[0], Vector3.ZERO) if not peau.is_empty() else AABB()
	for p in peau: bb = bb.expand(p)
	r.boite = bb
	r.ecart = maxf(absf((r.oeil_g as Vector3).x - (r.oeil_d as Vector3).x), 0.02)
	_reperes[m] = r
	return r

static func _gauss(d2: float, rayon: float) -> float:
	return exp(-d2 / (rayon * rayon))

## déplacement d'un point du visage pour ces traits (valeurs de -1 à 1)
static func deplacement(p: Vector3, r: Dictionary, t: Dictionary) -> Vector3:
	var d := Vector3.ZERO
	var bb: AABB = r.boite
	var e: float = r.ecart                       # écart des yeux : l'unité du visage
	var yeux_y: float = (r.oeil_g.y + r.oeil_d.y) * 0.5
	var bouche: Vector3 = r.bouche; var menton: Vector3 = r.menton; var nez: Vector3 = r.nez
	# rien ne bouge au bord du maillage (raccord avec la tête et le cou)
	var bord := smoothstep(bb.position.z, bb.position.z + e * 0.7, p.z) * (1.0 - smoothstep(bb.end.y - e * 0.35, bb.end.y, p.y))
	if bord <= 0.0: return d
	var bas := clampf((yeux_y - p.y) / maxf(yeux_y - menton.y, 0.01), 0.0, 1.3)   # 0 aux yeux, 1 au menton
	# largeur du visage (surtout le bas)
	var k := float(t.get("visage_largeur", 0.0))
	if k != 0.0: d.x += p.x * 0.15 * k * (0.35 + 0.65 * minf(bas, 1.0))
	# mâchoire : les angles de la mâchoire, sous la bouche
	k = float(t.get("machoire", 0.0))
	if k != 0.0:
		var wj := _gauss(pow(p.y - (bouche.y - e * 0.12), 2.0), e * 0.28) * smoothstep(e * 0.15, e * 0.6, absf(p.x))
		d.x += signf(p.x) * e * 0.16 * k * wj
	# menton : plus long ou plus court
	k = float(t.get("menton", 0.0))
	if k != 0.0:
		var wm := smoothstep(bouche.y, menton.y, p.y) * smoothstep(bouche.z - e * 0.9, bouche.z - e * 0.3, p.z)
		d.y -= e * 0.14 * k * wm
		d.z += e * 0.04 * k * wm
	# joues : plus rondes ou plus creuses
	k = float(t.get("joues", 0.0))
	if k != 0.0:
		for s: float in [1.0, -1.0]:
			var c := Vector3(s * e * 0.72, yeux_y - e * 0.45, bouche.z - e * 0.1)
			var w := _gauss(Vector2(p.x - c.x, p.y - c.y).length_squared(), e * 0.42)
			if signf(p.x) == s: d += Vector3(s * 0.75, 0.0, 0.45).normalized() * e * 0.12 * k * w
	# nez : plus grand (il avance) ou plus petit
	k = float(t.get("nez", 0.0))
	if k != 0.0:
		var wn := _gauss((p - nez).length_squared(), e * 0.26)
		d.z += e * 0.22 * k * wn
		d.y -= e * 0.04 * k * wn
		d.x += p.x * 0.6 * k * wn
	# yeux : écart et hauteur (tout ce qui est autour de chaque œil bouge ensemble)
	var ke := float(t.get("yeux_ecart", 0.0)); var kh := float(t.get("yeux_hauteur", 0.0))
	if ke != 0.0 or kh != 0.0:
		var oeil: Vector3 = r.oeil_g if p.x > 0.0 else r.oeil_d
		# un plateau : toutes les couches de l'œil (blanc, iris, reflets, cils, trait) bougent d'un bloc
		var dist := Vector2((p.x - oeil.x) * 0.85, p.y - oeil.y).length()
		var wo := 1.0 - smoothstep(e * 0.3, e * 0.62, dist)
		# rien ne se croise au milieu du visage
		var milieu := smoothstep(e * 0.08, e * 0.3, absf(p.x))
		d.x += signf(p.x) * e * 0.09 * ke * wo * milieu
		d.y += e * 0.08 * kh * wo
	return d * bord

## une copie du maillage du visage avec ces traits ; null si tous les traits sont à 0
static func deformer(orig: ArrayMesh, t: Dictionary) -> ArrayMesh:
	var vide := true
	for n in TRAITS:
		if absf(float(t.get(n, 0.0))) > 0.001: vide = false
	if vide: return null
	# les mêmes traits reviennent souvent (un habitant qui réapparaît) : on garde les derniers visages calculés
	var cle := str(orig.get_rid().get_id())
	for n in TRAITS: cle += ",%.3f" % float(t.get(n, 0.0))
	if _faits.has(cle): return _faits[cle]
	var r := reperes(orig)
	var m := ArrayMesh.new()
	m.blend_shape_mode = orig.blend_shape_mode
	for b in orig.get_blend_shape_count(): m.add_blend_shape(orig.get_blend_shape_name(b))
	for i in orig.get_surface_count():
		var arr := orig.surface_get_arrays(i)
		var formes := orig.surface_get_blend_shape_arrays(i)
		var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var dep := PackedVector3Array(); dep.resize(v.size())
		var bouge := PackedInt32Array()
		for k in v.size():
			var d := deplacement(v[k], r, t)
			if d.length_squared() > 1e-12:
				dep[k] = d; bouge.append(k)
				v[k] += d
		arr[Mesh.ARRAY_VERTEX] = v
		# les formes (cibles absolues) suivent le même déplacement
		if orig.blend_shape_mode == Mesh.BLEND_SHAPE_MODE_NORMALIZED:
			for f in formes.size():
				var fv: PackedVector3Array = formes[f][Mesh.ARRAY_VERTEX]
				for k in bouge: fv[k] += dep[k]
				formes[f][Mesh.ARRAY_VERTEX] = fv
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, formes)
		m.surface_set_material(i, orig.surface_get_material(i))
		m.surface_set_name(i, orig.surface_get_name(i))
	if _faits.size() > 40: _faits.erase(_faits.keys()[0])
	_faits[cle] = m
	return m
