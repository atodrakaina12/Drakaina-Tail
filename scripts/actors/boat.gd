class_name Barque extends Node3D
## Voilier des quais : on monte à bord (E), on navigue sur la mer, les fleuves et les lacs (ZQSD),
## et on accoste près d'un rivage (E). Il tangue doucement avec la houle.

var hull: MeshInstance3D
var sail: MeshInstance3D
var speed := 0.0
var heading := 0.0
var t := 0.0
var roll_amount := 1.0
var eaux: Node                  # les eaux du monde : niveau de la mer, des lacs et des fleuves
var niveau_ici := 0.0
const MAXV := 11.0
const ACC := 3.2

func setup():
	var k := Kit.new({"wood": 1.6, "paint": 1.4, "cloth": 2.0, "metal": 1.0})
	var mats := {}
	var wm := StandardMaterial3D.new(); wm.albedo_texture = load("res://assets/tex/wood_alb.png"); wm.vertex_color_use_as_albedo = true
	wm.normal_enabled = true; wm.normal_texture = load("res://assets/tex/wood_nrm.png"); wm.roughness = 0.8; wm.cull_mode = BaseMaterial3D.CULL_DISABLED
	mats["wood"] = wm
	var pm := StandardMaterial3D.new(); pm.vertex_color_use_as_albedo = true; pm.roughness = 0.55; pm.cull_mode = BaseMaterial3D.CULL_DISABLED
	mats["paint"] = pm
	var cm := StandardMaterial3D.new(); cm.vertex_color_use_as_albedo = true; cm.roughness = 0.95; cm.cull_mode = BaseMaterial3D.CULL_DISABLED
	mats["cloth"] = cm
	var mm := StandardMaterial3D.new(); mm.albedo_color = Color(0.2, 0.2, 0.22); mm.metallic = 0.6; mm.roughness = 0.4
	mats["metal"] = mm
	# coque : sections le long de l'axe (proue vers +Z)
	var L := 6.4; var Wd := 2.2; var Hh := 1.0
	var n := 9
	var prev := []
	for i in n + 1:
		var u := float(i) / n
		var z := -L * 0.5 + u * L
		var w := Wd * 0.5 * pow(sin(PI * clampf(u * 0.92 + 0.06, 0.0, 1.0)), 0.55) * (1.0 if u < 0.85 else lerpf(1.0, 0.2, (u - 0.85) / 0.15))
		var keel := -0.75 + 0.35 * pow(absf(u - 0.45) * 2.0, 2.0)
		var top := 0.45 + 0.25 * pow(u, 3.0)
		var sec := [Vector3(-w, top, z), Vector3(-w * 0.85, 0.0, z), Vector3(-w * 0.35, keel * 0.8, z), Vector3(0, keel, z), Vector3(w * 0.35, keel * 0.8, z), Vector3(w * 0.85, 0.0, z), Vector3(w, top, z)]
		if prev.size() > 0:
			for j in sec.size() - 1:
				var col := Color(0.55, 0.36, 0.22) if j in [0, 5] else Color(0.42, 0.26, 0.16)
				if j in [1, 4]: col = Color(0.15, 0.32, 0.55)
				k.quad("wood" if col.b < 0.4 else "paint", prev[j], sec[j], sec[j + 1], prev[j + 1], col)
		prev = sec
	# pont et bancs
	k.box("wood", Vector3(0, 0.18, -0.2), Vector3(0.82, 0.04, 2.5), Basis.IDENTITY, Color(0.7, 0.52, 0.32))
	for z in [-1.6, 0.9]:
		k.box("wood", Vector3(0, 0.42, z), Vector3(0.85, 0.05, 0.22), Basis.IDENTITY, Color(0.6, 0.42, 0.26))
	# bastingage
	for s in [-1.0, 1.0]:
		k.box("wood", Vector3(s * 1.0, 0.55, -0.3), Vector3(0.05, 0.05, 2.6), Basis.IDENTITY, Color(0.5, 0.33, 0.2))
	# mât, bôme et voile
	k.cyl("wood", Vector3(0, 0.1, 0.6), Vector3(0, 6.2, 0.6), 0.09, 0.06, 8, Color(0.6, 0.45, 0.3))
	k.cyl("wood", Vector3(0, 1.3, 0.6), Vector3(0, 1.3, -2.4), 0.06, 0.05, 6, Color(0.6, 0.45, 0.3))
	k.cyl("metal", Vector3(0, 6.2, 0.6), Vector3(0, 0.6, 3.1), 0.012, 0.012, 4, Color.WHITE, false)
	hull = k.commit_to(self, mats, "Coque")
	var ks := Kit.new({"cloth": 2.0})
	var sc := Color(0.96, 0.93, 0.86)
	ks.tri("cloth", Vector3(0, 1.4, 0.5), Vector3(0, 6.0, 0.55), Vector3(0, 1.4, -2.35), sc)
	ks.tri("cloth", Vector3(0, 1.1, 0.75), Vector3(0, 5.6, 0.7), Vector3(0, 0.75, 2.9), Color(0.85, 0.25, 0.22))
	sail = ks.commit_to(self, mats, "Voile")
	# emblème de la guilde sur la voile
	var lbl := Label3D.new(); lbl.text = "✦"; lbl.font_size = 220; lbl.pixel_size = 0.006
	lbl.modulate = Color(0.75, 0.18, 0.16); lbl.position = Vector3(0.04, 3.0, -0.6); lbl.rotation.y = PI * 0.5
	lbl.double_sided = true; add_child(lbl)

## navigation : entrée ZQSD ; renvoie la vitesse
func sail_step(delta: float, inp: Vector2) -> float:
	t += delta
	var want := -inp.y * MAXV
	if want < 0.0: want *= 0.35
	speed = move_toward(speed, want, ACC * delta)
	heading -= inp.x * delta * (0.35 + absf(speed) * 0.06)
	var dir := Vector3(sin(heading), 0, cos(heading))
	var np := global_position + dir * speed * delta
	# on reste sur l'eau : la coque ne monte pas sur la plage ni sur les rochers
	var probe := np + dir * signf(speed) * 3.2
	var lp := niveau(probe.x, probe.z)
	if lp < -999.0 or WD.h0(probe.x, probe.z) > lp - 0.45 or not WD.PLAY.has_point(Vector2(probe.x, probe.z)):
		speed = 0.0
	else:
		global_position = Vector3(np.x, global_position.y, np.z)
	var lv := niveau(global_position.x, global_position.z)
	if lv > -999.0: niveau_ici = lerpf(niveau_ici, lv, 1.0 - exp(-delta * 3.0)) if absf(niveau_ici - lv) < 3.0 else lv
	var bob := sin(t * 1.3) * 0.06 * roll_amount
	rotation = Vector3(sin(t * 0.9) * 0.025 * roll_amount + speed * 0.004, heading, sin(t * 1.1) * 0.05 * roll_amount - inp.x * speed * 0.006)
	position.y = niveau_ici + bob
	return speed

## niveau de l'eau en (x, z) : mer, lac ou fleuve (-1000 : pas d'eau)
func niveau(x: float, z: float) -> float:
	if eaux: return eaux.water_level(x, z)
	return WD.SEA if WD.h0(x, z) < WD.SEA else -1000.0

var pilote := false             # quelqu'un est à bord (le joueur fait avancer la barque)

## amarrée : elle tangue doucement sur place
func _process(delta: float) -> void:
	if pilote: return
	t += delta
	var bob := sin(t * 1.3) * 0.06 * roll_amount
	rotation = Vector3(sin(t * 0.9) * 0.025 * roll_amount, heading, sin(t * 1.1) * 0.05 * roll_amount)
	position.y = niveau_ici + bob

## point de la terre ferme le plus proche (pour accoster), ou Vector3.INF : rivage, ou quai bâti au-dessus de l'eau
## (pas un toit : à plus de 4 m au-dessus de l'eau, ce n'est pas un endroit où descendre)
func landing_point() -> Vector3:
	var esp := get_world_3d().direct_space_state
	for r in [3.5, 5.0, 7.0, 9.0, 12.0, 15.0]:
		for i in 24:
			var a := TAU * i / 24.0
			var x: float = global_position.x + sin(a) * r; var z: float = global_position.z + cos(a) * r
			var g := WD.h(x, z)
			var q := PhysicsRayQueryParameters3D.create(Vector3(x, niveau_ici + 8.0, z), Vector3(x, niveau_ici - 0.5, z))
			var hit := esp.intersect_ray(q)
			if not hit.is_empty(): g = (hit.position as Vector3).y
			if g > niveau_ici + 0.25 and g < niveau_ici + 4.0:
				return Vector3(x, g + 0.2, z)
	return Vector3.INF
