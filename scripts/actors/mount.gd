class_name Monture extends Node3D
## Monture du joueur (cheval de Magnélia au départ) : galop animé, vitesse selon la monture,
## et pose du cavalier assis sur la selle (jambes écartées, genoux pliés, mains aux rênes).

const SCALE := 0.0112
const SADDLE := Vector3(0, 0.5, -0.2)        # pieds du cavalier (la hauteur suit le dos pendant le galop)
const SEAT_Z := -0.2
const COLORS := {
	"cheval": Color(1.0, 1.0, 1.0), "loup": Color(1.6, 1.65, 1.75), "chameau": Color(1.45, 1.2, 0.8),
	"lezard": Color(0.65, 1.1, 0.55), "licorne": Color(1.9, 1.85, 1.9), "griffon": Color(1.25, 0.95, 0.55), "destrier": Color(0.35, 0.3, 0.32),
}
const PRICES := {"loup": 18000, "chameau": 15000, "lezard": 32000, "destrier": 25000, "licorne": 60000, "griffon": 90000}
var kind := "cheval"
var model: Node3D
var ap: AnimationPlayer
var anim := ""
var speed := 0.0
## monture laissée dans le monde : elle accourt quand on la siffle, puis attend
var state := ""            # "" (montée ou absente), "arrive", "attend"
var target := Vector3.ZERO
var face := 0.0
var body: StaticBody3D
signal arrived

var back_mi: MeshInstance3D
var back_base := PackedVector3Array()
var back_bs := []
var back_y0 := 1.36
var back_w := Vector3(1, 0, 0)

func setup(k: String) -> void:
	kind = k
	model = load("res://assets/anims/Horse.glb").instantiate()
	model.scale = Vector3.ONE * SCALE
	add_child(model)
	var aps := model.find_children("*", "AnimationPlayer", true, false)
	if aps.size() > 0:
		ap = aps[0]
		var l := ap.get_animation_list()
		if l.size() > 0:
			anim = l[0]
			var a := ap.get_animation(anim); a.loop_mode = Animation.LOOP_LINEAR
	_find_back()
	var tint: Color = COLORS.get(k, Color.WHITE)
	for mi in model.find_children("*", "MeshInstance3D", true, false):
		var m: MeshInstance3D = mi
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		for i in m.mesh.get_surface_count():
			var base := m.mesh.surface_get_material(i)
			var mat := StandardMaterial3D.new()
			mat.vertex_color_use_as_albedo = true
			mat.vertex_color_is_srgb = true
			mat.albedo_color = tint
			mat.roughness = 0.75
			if base is StandardMaterial3D and (base as StandardMaterial3D).albedo_texture:
				mat.albedo_texture = (base as StandardMaterial3D).albedo_texture
			m.set_surface_override_material(i, mat)
	if kind == "licorne":
		var horn := MeshInstance3D.new(); var cm := CylinderMesh.new()
		cm.top_radius = 0.0; cm.bottom_radius = 0.05; cm.height = 0.45; horn.mesh = cm
		var hm := StandardMaterial3D.new(); hm.albedo_color = Color(1.0, 0.85, 0.4); hm.metallic = 0.6; hm.roughness = 0.3
		horn.material_override = hm
		horn.position = Vector3(0, 2.12, 1.28); horn.rotation = Vector3(0.9, 0, 0)
		add_child(horn)

## sommets du dos sous la selle, pour suivre le galop (le cavalier monte et descend avec le cheval)
func _find_back() -> void:
	for mi in model.find_children("*", "MeshInstance3D", true, false):
		var m: MeshInstance3D = mi
		if m.mesh == null or m.mesh.get_blend_shape_count() == 0: continue
		var arr := m.mesh.surface_get_arrays(0)
		var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var bsa := m.mesh.surface_get_blend_shape_arrays(0)
		var xf := m.transform
		var n: Node = m.get_parent()
		while n != null and n != model:
			if n is Node3D: xf = (n as Node3D).transform * xf
			n = n.get_parent()
		xf = Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * SCALE), Vector3.ZERO) * xf
		# triangle du dessus du dos juste sous la selle (au repos), et sa position dans ce triangle
		var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX] if arr[Mesh.ARRAY_INDEX] != null else PackedInt32Array()
		var ntri: int = idx.size() / 3 if idx.size() > 0 else v.size() / 3
		var q := Vector2(0.0, SEAT_Z)
		var best_y := -1e9
		var best := []
		for t in ntri:
			var ia: int = idx[t * 3] if idx.size() > 0 else t * 3
			var ib: int = idx[t * 3 + 1] if idx.size() > 0 else t * 3 + 1
			var ic: int = idx[t * 3 + 2] if idx.size() > 0 else t * 3 + 2
			var pa: Vector3 = xf * v[ia]
			var pb: Vector3 = xf * v[ib]
			var pc: Vector3 = xf * v[ic]
			var den := (pb.z - pc.z) * (pa.x - pc.x) + (pc.x - pb.x) * (pa.z - pc.z)
			if absf(den) < 1e-9: continue
			var wa := ((pb.z - pc.z) * (q.x - pc.x) + (pc.x - pb.x) * (q.y - pc.z)) / den
			var wb := ((pc.z - pa.z) * (q.x - pc.x) + (pa.x - pc.x) * (q.y - pc.z)) / den
			var wc := 1.0 - wa - wb
			if wa < -0.001 or wb < -0.001 or wc < -0.001: continue
			var y := pa.y * wa + pb.y * wb + pc.y * wc
			if y > best_y:
				best_y = y
				best = [ia, ib, ic, wa, wb, wc]
		if best.is_empty(): continue
		back_mi = m
		back_w = Vector3(best[3], best[4], best[5])
		for k in 3: back_base.append(xf * v[best[k]])
		for bsd in bsa:
			var pv: PackedVector3Array = bsd[Mesh.ARRAY_VERTEX]
			var lst := PackedVector3Array()
			for k in 3: lst.append(xf * pv[best[k]])
			back_bs.append(lst)
		back_y0 = back_height()
		return

## hauteur du dos (repère de la monture) à cet instant du galop
func back_height() -> float:
	if back_mi == null: return 1.36
	var y := 0.0
	var n: int = back_mi.mesh.get_blend_shape_count()
	for k in 3:
		var p := back_base[k]
		for b in mini(n, back_bs.size()):
			var w := back_mi.get_blend_shape_value(b)
			if w != 0.0: p += ((back_bs[b] as PackedVector3Array)[k] - back_base[k]) * w
		y += p.y * back_w[k]
	return y

## obstacle quand elle attend (on ne lui passe pas au travers)
func set_solid(on: bool) -> void:
	if on and body == null:
		body = StaticBody3D.new(); body.name = "Obstacle"
		var cs := CollisionShape3D.new(); var bs := BoxShape3D.new(); bs.size = Vector3(0.62, 1.5, 2.1)
		cs.shape = bs; cs.position = Vector3(0, 0.95, -0.1); body.add_child(cs)
		add_child(body)
	elif not on and body != null:
		body.queue_free(); body = null

## accourir jusqu'à p, puis se tourner vers face
func come_to(p: Vector3, face_yaw: float) -> void:
	target = p; face = face_yaw; state = "arrive"
	set_solid(false)

func tick(delta: float) -> void:
	if state == "arrive":
		var to := target - global_position; to.y = 0.0
		var d := to.length()
		if d < 0.3:
			state = "attend"; drive(0.0, delta); set_solid(true); arrived.emit(); return
		var v := clampf(d * 1.3, 1.7, 9.5)
		var dir := to / d
		rotation.y = lerp_angle(rotation.y, atan2(dir.x, dir.z), 1.0 - exp(-delta * (6.0 if d > 3.0 else 3.0)))
		var fw := Vector3(sin(rotation.y), 0.0, cos(rotation.y))
		var stp := minf(d, v * delta) * clampf(fw.dot(dir) * 1.3, 0.25, 1.0)
		global_position += dir * stp
		global_position.y = lerpf(global_position.y, WD.h(global_position.x, global_position.z), 1.0 - exp(-delta * 12.0))
		drive(v, delta)
	elif state == "attend":
		rotation.y = lerp_angle(rotation.y, face, 1.0 - exp(-delta * 2.5))
		global_position.y = WD.h(global_position.x, global_position.z)
		drive(0.0, delta)

## vitesse au sol (m/s) : le galop accompagne le déplacement
func drive(v: float, delta: float) -> void:
	speed = v
	if ap == null or anim == "": return
	if v < 0.3:
		if ap.is_playing():
			ap.stop(); ap.play(anim); ap.seek(0.0, true); ap.pause()
	else:
		if not ap.is_playing() or ap.current_animation != anim: ap.play(anim)
		ap.speed_scale = clampf(v / 9.0, 0.35, 1.6)


## Pose du cavalier : appliquée après l'animation du personnage
class RiderPose extends SkeletonModifier3D:
	var fwd := Vector3(0, 0, 1)
	var ready_axes := false

	func _axes(sk: Skeleton3D):
		var lf := sk.find_bone("LeftFoot"); var lt := sk.find_bone("LeftToes")
		if lf >= 0 and lt >= 0:
			var d := sk.get_bone_global_rest(lt).origin - sk.get_bone_global_rest(lf).origin
			d.y = 0.0
			if d.length() > 0.01: fwd = d.normalized()
		ready_axes = true

	func _rot(sk: Skeleton3D, bone: String, axis: Vector3, ang: float):
		var b := sk.find_bone(bone)
		if b < 0: return
		var p := sk.get_bone_parent(b)
		var pg := sk.get_bone_global_pose(p) if p >= 0 else Transform3D()
		var g := pg * sk.get_bone_pose(b)
		var ng := Transform3D(Basis(axis.normalized(), ang) * g.basis, g.origin)
		var nl := pg.affine_inverse() * ng
		sk.set_bone_pose_rotation(b, nl.basis.get_rotation_quaternion())

	func _process_modification() -> void:
		_apply()

	func _process_modification_with_delta(_d: float) -> void:
		_apply()

	func _apply():
		var sk := get_skeleton()
		if sk == null: return
		if not ready_axes: _axes(sk)
		var right := fwd.cross(Vector3.UP).normalized()
		_rot(sk, "Hips", right, -0.08)
		_rot(sk, "Spine", right, 0.16)
		_rot(sk, "Head", right, -0.1)
		for side in [["Left", 1.0], ["Right", -1.0]]:
			var s: String = side[0]; var sg: float = side[1]
			_rot(sk, s + "UpperLeg", right, 0.95)          # cuisses vers l'avant…
			_rot(sk, s + "UpperLeg", fwd, 0.72 * sg)       # … bien écartées autour du dos
			_rot(sk, s + "LowerLeg", right, -1.2)          # tibias le long des flancs
			_rot(sk, s + "Foot", right, 0.3)
			_rot(sk, s + "UpperArm", right, 0.45)          # bras un peu vers l'avant
			_rot(sk, s + "LowerArm", right, 1.05)          # mains aux rênes
			_rot(sk, s + "UpperArm", Vector3.UP, -0.22 * sg)

## Geste pour siffler sa monture : main droite à la bouche, tête un peu levée
class WhistlePose extends SkeletonModifier3D:
	var fwd := Vector3(0, 0, 1)
	var ready_axes := false
	func _axes(sk: Skeleton3D):
		var lf := sk.find_bone("LeftFoot"); var lt := sk.find_bone("LeftToes")
		if lf >= 0 and lt >= 0:
			var d := sk.get_bone_global_rest(lt).origin - sk.get_bone_global_rest(lf).origin
			d.y = 0.0
			if d.length() > 0.01: fwd = d.normalized()
		ready_axes = true
	func _rot(sk: Skeleton3D, bone: String, axis: Vector3, ang: float):
		var b := sk.find_bone(bone)
		if b < 0: return
		var p := sk.get_bone_parent(b)
		var pg := sk.get_bone_global_pose(p) if p >= 0 else Transform3D()
		var g := pg * sk.get_bone_pose(b)
		var ng := Transform3D(Basis(axis.normalized(), ang) * g.basis, g.origin)
		sk.set_bone_pose_rotation(b, (pg.affine_inverse() * ng).basis.get_rotation_quaternion())
	func _process_modification() -> void:
		_apply()
	func _process_modification_with_delta(_d: float) -> void:
		_apply()
	func _apply():
		var sk := get_skeleton()
		if sk == null: return
		if not ready_axes: _axes(sk)
		var right := fwd.cross(Vector3.UP).normalized()
		_rot(sk, "Head", right, -0.15)
		_rot(sk, "RightUpperArm", right, 0.7)
		_rot(sk, "RightUpperArm", Vector3.UP, 0.4)
		_rot(sk, "RightLowerArm", right, 2.25)
		_rot(sk, "RightLowerArm", Vector3.UP, 0.35)
