class_name Retarget
## Recible des animations capturées (squelette Mixamo) sur un squelette humanoïde VRM.
## Calcul dans l'espace du modèle : on reporte la rotation « par rapport à la pose de repos »
## de chaque os, ce qui fonctionne même si les os n'ont pas les mêmes axes.

const MAP := {
	"Hips": "Hips", "Spine": "Spine", "Chest": "Spine1", "UpperChest": "Spine2", "Neck": "Neck", "Head": "Head",
	"LeftShoulder": "LeftShoulder", "LeftUpperArm": "LeftArm", "LeftLowerArm": "LeftForeArm", "LeftHand": "LeftHand",
	"RightShoulder": "RightShoulder", "RightUpperArm": "RightArm", "RightLowerArm": "RightForeArm", "RightHand": "RightHand",
	"LeftUpperLeg": "LeftUpLeg", "LeftLowerLeg": "LeftLeg", "LeftFoot": "LeftFoot", "LeftToes": "LeftToeBase",
	"RightUpperLeg": "RightUpLeg", "RightLowerLeg": "RightLeg", "RightFoot": "RightFoot", "RightToes": "RightToeBase",
	"LeftThumbMetacarpal": "LeftHandThumb1", "LeftThumbProximal": "LeftHandThumb2", "LeftThumbDistal": "LeftHandThumb3",
	"LeftIndexProximal": "LeftHandIndex1", "LeftIndexIntermediate": "LeftHandIndex2", "LeftIndexDistal": "LeftHandIndex3",
	"LeftMiddleProximal": "LeftHandMiddle1", "LeftMiddleIntermediate": "LeftHandMiddle2", "LeftMiddleDistal": "LeftHandMiddle3",
	"LeftRingProximal": "LeftHandRing1", "LeftRingIntermediate": "LeftHandRing2", "LeftRingDistal": "LeftHandRing3",
	"LeftLittleProximal": "LeftHandPinky1", "LeftLittleIntermediate": "LeftHandPinky2", "LeftLittleDistal": "LeftHandPinky3",
	"RightThumbMetacarpal": "RightHandThumb1", "RightThumbProximal": "RightHandThumb2", "RightThumbDistal": "RightHandThumb3",
	"RightIndexProximal": "RightHandIndex1", "RightIndexIntermediate": "RightHandIndex2", "RightIndexDistal": "RightHandIndex3",
	"RightMiddleProximal": "RightHandMiddle1", "RightMiddleIntermediate": "RightHandMiddle2", "RightMiddleDistal": "RightHandMiddle3",
	"RightRingProximal": "RightHandRing1", "RightRingIntermediate": "RightHandRing2", "RightRingDistal": "RightHandRing3",
	"RightLittleProximal": "RightHandPinky1", "RightLittleIntermediate": "RightHandPinky2", "RightLittleDistal": "RightHandPinky3",
}

## les animations KayKit (Kay Lousberg, CC0) : squelette sans épaules ni cou ; « wrist » est le poignet
const MAP_KAYKIT := {
	"Hips": "hips", "Spine": "spine", "Chest": "chest", "Head": "head",
	"LeftUpperArm": "upperarm.l", "LeftLowerArm": "lowerarm.l", "LeftHand": "wrist.l",
	"RightUpperArm": "upperarm.r", "RightLowerArm": "lowerarm.r", "RightHand": "wrist.r",
	"LeftUpperLeg": "upperleg.l", "LeftLowerLeg": "lowerleg.l", "LeftFoot": "foot.l", "LeftToes": "toes.l",
	"RightUpperLeg": "upperleg.r", "RightLowerLeg": "lowerleg.r", "RightFoot": "foot.r", "RightToes": "toes.r",
}

class Src:
	var skel: Skeleton3D
	var map: Dictionary = MAP      # os VRM -> os de la source
	var ref: Dictionary = {}       # os -> rotation locale de la pose de référence (pose T), si elle diffère du repos
	var model: Transform3D   # squelette -> modèle
	var anims: Dictionary    # nom -> Animation
	var prefix: String
	var track_rot: Dictionary = {}  # anim -> {bone_idx: track}
	var track_pos: Dictionary = {}

static func node_to_root(n: Node) -> Transform3D:
	var t := Transform3D.IDENTITY
	while n != null and n.get_parent() != null:
		if n is Node3D: t = (n as Node3D).transform * t
		n = n.get_parent()
	return t

static func load_source(path: String, carte := MAP, pose_ref := "") -> Src:
	var sc: Node = load(path).instantiate()
	var s := Src.new()
	s.map = carte
	s.skel = sc.find_children("*", "Skeleton3D", true, false)[0]
	s.model = node_to_root(s.skel)
	s.prefix = "mixamorig_" if s.skel.find_bone("mixamorig_Hips") >= 0 else ""
	var ap: AnimationPlayer = sc.find_children("*", "AnimationPlayer", true, false)[0]
	var skp := String(sc.get_path_to(s.skel))  # chemin relatif à la racine du modèle
	var root_node: Node = ap.get_node(ap.root_node)
	skp = String(root_node.get_path_to(s.skel))
	for an in ap.get_animation_list():
		var a: Animation = ap.get_animation(an)
		s.anims[an] = a
		var tr := {}; var tp := {}
		for t in a.get_track_count():
			var p := String(a.track_get_path(t))
			var parts := p.split(":")
			if parts.size() < 2: continue
			var bi := s.skel.find_bone(parts[1])
			if bi < 0: continue
			if a.track_get_type(t) == Animation.TYPE_ROTATION_3D: tr[bi] = t
			elif a.track_get_type(t) == Animation.TYPE_POSITION_3D: tp[bi] = t
		s.track_rot[an] = tr; s.track_pos[an] = tp
	# la pose de référence (pose T) : les rotations sont reportées « par rapport » à elle
	if pose_ref != "" and s.anims.has(pose_ref):
		var a: Animation = s.anims[pose_ref]
		for bi in s.track_rot[pose_ref]:
			s.ref[bi] = a.rotation_track_interpolate(s.track_rot[pose_ref][bi], 0.0)
	s.set_meta("scene", sc)
	return s

static func _order(sk: Skeleton3D) -> PackedInt32Array:
	# os triés parents d'abord
	var out := PackedInt32Array()
	var done := {}
	var todo := range(sk.get_bone_count())
	while todo.size() > 0:
		var rest := []
		for i in todo:
			var p := sk.get_bone_parent(i)
			if p < 0 or done.has(p):
				out.append(i); done[i] = true
			else: rest.append(i)
		todo = rest
	return out

static func _global_rests(sk: Skeleton3D, model_basis: Basis, ref := {}) -> Array:
	var out := []
	out.resize(sk.get_bone_count())
	if ref.is_empty():
		for i in sk.get_bone_count():
			out[i] = model_basis * sk.get_bone_global_rest(i).basis.orthonormalized()
		return out
	for i in _order(sk):
		var lr: Basis = Basis(ref[i]) if ref.has(i) else sk.get_bone_rest(i).basis.orthonormalized()
		var par := sk.get_bone_parent(i)
		out[i] = ((out[par] as Basis) * lr) if par >= 0 else (model_basis * lr)
	return out

## Crée une Animation pour le squelette cible `tsk` (chemin `tpath` depuis la racine de l'AnimationPlayer).
static func bake(src: Src, anim_name: String, tsk: Skeleton3D, tpath: String, opts := {}) -> Animation:
	var a: Animation = src.anims[anim_name]
	var fps: float = opts.get("fps", 30.0)
	var in_place: bool = opts.get("in_place", true)
	var sk := src.skel
	var A := src.model.basis.orthonormalized()
	var srest := _global_rests(sk, A, src.ref)
	var trest := _global_rests(tsk, Basis.IDENTITY)
	var pairs := []  # [tbone, sbone]
	for tb in src.map:
		var ti := tsk.find_bone(tb)
		var si := sk.find_bone(src.prefix + String(src.map[tb]))
		if ti >= 0 and si >= 0: pairs.append([ti, si])
	var tmap := {}
	for p in pairs: tmap[p[0]] = p[1]
	# hauteurs de hanches pour l'échelle des déplacements
	var s_hips := sk.find_bone(src.prefix + String(src.map["Hips"]))
	var t_hips := tsk.find_bone("Hips")
	var s_h: float = (src.model * sk.get_bone_global_rest(s_hips)).origin.y
	var t_h: float = tsk.get_bone_global_rest(t_hips).origin.y
	var k := t_h / maxf(s_h, 0.001)
	var out := Animation.new()
	out.length = a.length
	out.loop_mode = opts.get("loop", Animation.LOOP_LINEAR)
	var rt := {}
	for p in pairs:
		var t := out.add_track(Animation.TYPE_ROTATION_3D)
		out.track_set_path(t, NodePath(tpath + ":" + tsk.get_bone_name(p[0])))
		rt[p[0]] = t
	var pt := out.add_track(Animation.TYPE_POSITION_3D)
	out.track_set_path(pt, NodePath(tpath + ":Hips"))
	var tr: Dictionary = src.track_rot[anim_name]
	var tp: Dictionary = src.track_pos[anim_name]
	var n := int(ceil(a.length * fps))
	# dérive horizontale moyenne (pour rester sur place)
	var p0 := Vector3.ZERO; var p1 := Vector3.ZERO
	if tp.has(s_hips):
		p0 = a.position_track_interpolate(tp[s_hips], 0.0)
		p1 = a.position_track_interpolate(tp[s_hips], a.length)
	var feet := [tsk.find_bone("LeftFoot"), tsk.find_bone("RightFoot")]
	var foot_track := [[], []]
	var nb := sk.get_bone_count()
	var sord := _order(sk)
	var tord := _order(tsk)
	var sw := []; sw.resize(nb)
	var tw := []; tw.resize(tsk.get_bone_count())
	# bras rapprochés du corps (option « bras ») : les personnages KayKit, trapus, gardent les bras très écartés
	var serre: float = opts.get("bras", 0.0)
	var cotes := []      # [os source du bras, os source enfant, os source du buste, os cibles du bras, signe]
	if serre > 0.0:
		for cote in [["Left", 1.0], ["Right", -1.0]]:
			var c := String(cote[0])
			var su := sk.find_bone(src.prefix + String(src.map.get(c + "UpperArm", "")))
			var sl := sk.find_bone(src.prefix + String(src.map.get(c + "LowerArm", "")))
			var sc := sk.find_bone(src.prefix + String(src.map.get("Chest", "")))
			var cibles := {}
			for nm in [c + "UpperArm", c + "LowerArm", c + "Hand"]:
				var ti := tsk.find_bone(nm)
				if ti >= 0: cibles[ti] = true
			for ti in tsk.get_bone_count():
				var nm2 := tsk.get_bone_name(ti)
				if nm2.begins_with(c) and (nm2.contains("Thumb") or nm2.contains("Index") or nm2.contains("Middle") or nm2.contains("Ring") or nm2.contains("Little")): cibles[ti] = true
			if su >= 0 and sl >= 0 and sc >= 0: cotes.append([su, sl, sc, cibles, float(cote[1])])
	var corr := {}       # os cible -> rotation (monde) à ajouter
	for f in n + 1:
		var time: float = minf(f / fps, a.length)
		# FK source
		for i in sord:
			var lr: Quaternion = a.rotation_track_interpolate(tr[i], time) if tr.has(i) else sk.get_bone_rest(i).basis.get_rotation_quaternion()
			var par := sk.get_bone_parent(i)
			var b := Basis(lr)
			sw[i] = (sw[par] * b) if par >= 0 else (A * b)
		# angle du bras depuis la verticale (vers le bas), dans le plan de face du buste : on le referme
		corr.clear()
		for cd in cotes:
			var C: Basis = sw[cd[2]]
			var dir: Vector3 = (sw[cd[0]] as Basis) * sk.get_bone_rest(cd[1]).origin.normalized()
			var dl := C.inverse() * dir
			var al := atan2(absf(dl.x), -dl.y)
			var w := sin(al) * sin(al) if al <= PI * 0.5 else maxf(cos((al - PI * 0.5) * 2.0), 0.0)
			var R := Basis((C * Vector3.BACK).normalized(), -float(cd[4]) * serre * w * clampf(Vector2(dl.x, dl.y).length() / maxf(dl.length(), 0.001) * 1.4, 0.0, 1.0))
			for ti in cd[3]: corr[ti] = R
		# FK cible
		for i in tord:
			var par := tsk.get_bone_parent(i)
			var pw: Basis = tw[par] if par >= 0 else Basis.IDENTITY
			var lb: Basis
			if tmap.has(i):
				var si: int = tmap[i]
				var D: Basis = sw[si] * srest[si].inverse()
				var w: Basis = D * trest[i]
				if corr.has(i): w = (corr[i] as Basis) * w
				lb = (pw.inverse() * w).orthonormalized()
				out.rotation_track_insert_key(rt[i], time, lb.get_rotation_quaternion())
			else:
				lb = tsk.get_bone_pose(i).basis.orthonormalized() if opts.get("use_pose", false) else tsk.get_bone_rest(i).basis.orthonormalized()
			tw[i] = pw * lb
		# hanches
		var hp := tsk.get_bone_rest(t_hips).origin
		if tp.has(s_hips):
			var sp: Vector3 = a.position_track_interpolate(tp[s_hips], time)
			if in_place:
				var u := time / maxf(a.length, 0.001)
				var drift := p0.lerp(p1, u)
				sp.x -= drift.x - p0.x; sp.z -= drift.z - p0.z
			var sp0: Vector3 = sk.get_bone_rest(s_hips).origin
			var dm: Vector3 = (src.model.basis * (sp - sp0)) * k
			if in_place: dm.x *= 0.6; dm.z *= 0.6
			var par := tsk.get_bone_parent(t_hips)
			var pwb: Basis = Basis.IDENTITY
			if par >= 0: pwb = tsk.get_bone_global_rest(par).basis.orthonormalized()
			hp = hp + pwb.inverse() * dm
		out.position_track_insert_key(pt, time, hp)
		# positions des pieds (FK des positions) pour mesurer la foulée
		var tp_pos := {}
		for i in tord:
			var par := tsk.get_bone_parent(i)
			if par < 0:
				tp_pos[i] = hp if i == t_hips else tsk.get_bone_rest(i).origin
			else:
				var lo: Vector3 = hp if i == t_hips else tsk.get_bone_rest(i).origin
				tp_pos[i] = (tp_pos[par] as Vector3) + (tw[par] as Basis) * lo
		for fi in 2:
			if feet[fi] >= 0: foot_track[fi].append([time, tp_pos[feet[fi]]])
	# vitesse au sol : quand un pied est au plus bas, il recule à la vitesse de marche
	var speeds := []
	for fi in 2:
		var tr2: Array = foot_track[fi]
		if tr2.size() < 3: continue
		var ymin := 1e9
		for e in tr2: ymin = minf(ymin, (e[1] as Vector3).y)
		for k2 in range(1, tr2.size()):
			var a0: Vector3 = tr2[k2 - 1][1]; var a1: Vector3 = tr2[k2][1]
			if a0.y < ymin + 0.025 and a1.y < ymin + 0.025:
				var dt: float = tr2[k2][0] - tr2[k2 - 1][0]
				if dt > 0.0: speeds.append(-(a1.z - a0.z) / dt)
	var ns := 0.0
	if speeds.size() > 0:
		speeds.sort()
		ns = speeds[speeds.size() / 2]
	out.set_meta("natural_speed", absf(ns))
	return out
