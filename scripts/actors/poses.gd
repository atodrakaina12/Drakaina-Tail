class_name PosesDuCorps extends SkeletonModifier3D
## Poses ajoutées par-dessus les animations du personnage (squelette humanoïde VRM, il regarde vers +Z) :
## - saut : jambes repliées en montant, bras écartés et jambes tendues vers le sol en retombant ;
## - réception : les genoux fléchissent un court instant quand on retombe d'assez haut ;
## - nage : crawl quand on avance (corps allongé, bras qui tournent, battements de jambes),
##   sur place sinon (corps droit, bras qui godillent devant soi, jambes qui pédalent).
## L'acteur règle saut, vy, reception, nage et nage_v à chaque image.

var saut := 0.0          # 0 au sol, 1 en l'air
var vy := 0.0            # vitesse verticale (m/s)
var reception := 0.0     # 1 juste après une retombée, revient à 0
var nage := 0.0          # 0 hors de l'eau, 1 en nageant
var nage_v := 0.0        # 0 sur place, 1 crawl
var t := 0.0
var _os := {}

const NOMS := ["Hips", "Spine", "Chest", "UpperChest", "Neck", "Head",
	"LeftUpperLeg", "RightUpperLeg", "LeftLowerLeg", "RightLowerLeg", "LeftFoot", "RightFoot",
	"LeftUpperArm", "RightUpperArm", "LeftLowerArm", "RightLowerArm", "LeftHand", "RightHand"]

func _pret(sk: Skeleton3D) -> bool:
	if _os.is_empty():
		for n in NOMS: _os[n] = sk.find_bone(n)
	return int(_os.Hips) >= 0 and int(_os.LeftUpperLeg) >= 0 and int(_os.LeftLowerLeg) >= 0 and int(_os.LeftUpperArm) >= 0

func _process_modification_with_delta(delta: float) -> void:
	t += delta
	_appliquer()

func _appliquer() -> void:
	var sk := get_skeleton()
	if sk == null or not _pret(sk): return
	if nage > 0.01:
		_nage(sk, nage, nage_v)
		return
	if saut > 0.01: _saut(sk, saut)
	if reception > 0.01: _reception(sk, reception)

# ---------------------------------------------------------------- outils
## tourne un os autour d'un axe du repère du squelette (rotation ajoutée à sa pose actuelle)
func _tourne(sk: Skeleton3D, nom: String, axe: Vector3, ang: float) -> void:
	var b: int = _os.get(nom, -1)
	if b < 0 or absf(ang) < 0.0001: return
	var p := sk.get_bone_parent(b)
	var pg := sk.get_bone_global_pose(p) if p >= 0 else Transform3D()
	var g := pg * sk.get_bone_pose(b)
	var nb := Basis(axe.normalized(), ang) * g.basis
	sk.set_bone_pose_rotation(b, (pg.basis.inverse() * nb).get_rotation_quaternion())

## oriente un os pour que la direction vers son os enfant soit d (repère du squelette), dosé par k
func _vise(sk: Skeleton3D, nom: String, enfant: String, d: Vector3, k: float) -> void:
	var b: int = _os.get(nom, -1); var c: int = _os.get(enfant, -1)
	if b < 0 or c < 0 or k <= 0.0: return
	var g := sk.get_bone_global_pose(b)
	var cur := sk.get_bone_global_pose(c).origin - g.origin
	if cur.length() < 0.0001 or d.length() < 0.0001: return
	var q := Quaternion(cur.normalized(), d.normalized())
	if k < 1.0: q = Quaternion.IDENTITY.slerp(q, k)
	var p := sk.get_bone_parent(b)
	var pg := sk.get_bone_global_pose(p) if p >= 0 else Transform3D()
	var nb := Basis(q) * g.basis
	sk.set_bone_pose_rotation(b, (pg.basis.inverse() * nb).get_rotation_quaternion())

## direction d'une jambe ou d'un bras : angle a autour de l'axe latéral (0 = vers le bas, + = vers l'avant)
static func _dir(bas: Vector3, avant: Vector3, a: float) -> Vector3:
	return (bas * cos(a) + avant * sin(a)).normalized()

# ---------------------------------------------------------------- saut et réception
func _saut(sk: Skeleton3D, k: float) -> void:
	var monte := clampf(vy / 5.5, -1.0, 1.0)          # +1 en montant, -1 en retombant vite
	var m := clampf(monte * 0.5 + 0.5, 0.0, 1.0)
	var bas := Vector3.DOWN; var avant := Vector3.BACK  # le personnage regarde vers +Z
	# cuisses vers l'avant (plus en montant), genoux pliés, une jambe un peu plus que l'autre
	var cuisse := lerpf(0.3, 0.95, m)
	var genou := lerpf(0.55, 1.45, m)
	_vise(sk, "LeftUpperLeg", "LeftLowerLeg", _dir(bas, avant, cuisse + 0.12), k)
	_vise(sk, "RightUpperLeg", "RightLowerLeg", _dir(bas, avant, cuisse - 0.18), k)
	_vise(sk, "LeftLowerLeg", "LeftFoot", _dir(bas, avant, cuisse + 0.12 - genou), k)
	_vise(sk, "RightLowerLeg", "RightFoot", _dir(bas, avant, cuisse - 0.18 - genou * 0.85), k)
	# bras : levés vers l'avant en montant, écartés pour l'équilibre en retombant
	for s: float in [1.0, -1.0]:
		var cote := Vector3(s, 0, 0)          # +X : la gauche du personnage
		var d_monte := (cote * 0.45 + Vector3.UP * 0.35 + avant * 0.55).normalized()
		var d_tombe := (cote * 0.95 + Vector3.UP * 0.3 + avant * 0.1).normalized()
		var d := d_tombe.slerp(d_monte, m)
		var haut := "LeftUpperArm" if s > 0 else "RightUpperArm"
		var bas_b := "LeftLowerArm" if s > 0 else "RightLowerArm"
		var main := "LeftHand" if s > 0 else "RightHand"
		_vise(sk, haut, bas_b, d, k * 0.85)
		_vise(sk, bas_b, main, (d + Vector3.UP * 0.25 + avant * 0.2).normalized(), k * 0.7)
	# le buste se penche un peu en avant en montant
	_tourne(sk, "Spine", Vector3.RIGHT, 0.12 * m * k)

func _reception(sk: Skeleton3D, r: float) -> void:
	var k := sin(r * PI * 0.5)
	var bas := Vector3.DOWN; var avant := Vector3.BACK
	for s: float in [1.0, -1.0]:
		var cuisse := "LeftUpperLeg" if s > 0 else "RightUpperLeg"
		var tibia := "LeftLowerLeg" if s > 0 else "RightLowerLeg"
		var pied := "LeftFoot" if s > 0 else "RightFoot"
		_vise(sk, cuisse, tibia, _dir(bas, avant, 0.75), k)
		_vise(sk, tibia, pied, _dir(bas, avant, -0.45), k)
	_tourne(sk, "Spine", Vector3.RIGHT, 0.28 * k)
	_tourne(sk, "Head", Vector3.RIGHT, -0.12 * k)

# ---------------------------------------------------------------- nage
func _nage(sk: Skeleton3D, k: float, v: float) -> void:
	# corps : penché vers l'avant jusqu'à l'horizontale en crawl (la tête part vers +Z)
	var penche := lerpf(0.22, 1.32, v)
	_tourne(sk, "Hips", Vector3.RIGHT, penche * k)
	var hb: int = _os.Hips
	var B := sk.get_bone_global_pose(hb).basis.orthonormalized()
	var bx := B.x.normalized()                  # gauche du corps
	var by := B.y.normalized()                  # vers la tête
	var bz := B.z.normalized()                  # côté du ventre
	# la tête se relève pour regarder devant soi
	_tourne(sk, "Neck", bx, -penche * 0.45 * k)
	_tourne(sk, "Head", bx, -penche * 0.3 * k)
	# bras
	var freq := lerpf(0.45, 0.8, v)
	var ph := t * TAU * freq
	for s: float in [1.0, -1.0]:
		var phi: float = ph + (0.0 if s > 0 else PI)
		# crawl : le bras tourne dans le plan du corps (au-dessus de la tête -> sous le ventre -> le long du corps -> par-dessus le dos)
		var d_crawl := (bx * s * 0.2 + by * cos(phi) + bz * sin(phi)).normalized()
		# sur place : les bras godillent devant soi, de gauche à droite
		var g := sin(t * 2.4 + (0.0 if s > 0 else PI)) * 0.45
		var d_place := (bx * s * (0.55 + g) + bz * 0.8 - by * 0.25).normalized()
		var d := d_place.slerp(d_crawl, v)
		var haut := "LeftUpperArm" if s > 0 else "RightUpperArm"
		var bas_b := "LeftLowerArm" if s > 0 else "RightLowerArm"
		var main := "LeftHand" if s > 0 else "RightHand"
		_vise(sk, haut, bas_b, d, k)
		# l'avant-bras se plie pendant le retour du bras au-dessus de l'eau
		var plie := (0.55 * maxf(-sin(phi), 0.0)) * v + 0.25 * (1.0 - v)
		_vise(sk, bas_b, main, (d + bz * plie + by * 0.1 * (1.0 - v)).normalized(), k)
	# jambes : battements alternés en crawl, pédalage sur place
	var bat := sin(t * TAU * lerpf(0.9, 1.7, v))
	for s: float in [1.0, -1.0]:
		var ph2 := bat * s
		var cuisse := "LeftUpperLeg" if s > 0 else "RightUpperLeg"
		var tibia := "LeftLowerLeg" if s > 0 else "RightLowerLeg"
		var pied := "LeftFoot" if s > 0 else "RightFoot"
		var d_c := (-by + bz * (0.2 * ph2) + bx * s * 0.06).normalized()
		var d_t := (-by + bz * (0.2 * ph2 - 0.28) + bx * s * 0.04).normalized()
		var tour := t * TAU * 0.6 + (0.0 if s > 0 else PI)
		var d_c0 := (-by + bz * (0.35 + 0.25 * sin(tour)) + bx * s * 0.18).normalized()
		var d_t0 := (-by + bz * (0.05 + 0.2 * cos(tour)) + bx * s * 0.12).normalized()
		_vise(sk, cuisse, tibia, d_c0.slerp(d_c, v), k)
		_vise(sk, tibia, pied, d_t0.slerp(d_t, v), k)
