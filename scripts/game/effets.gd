class_name Effets
## Effets visuels du combat (étape 14), tous faits de particules et de formes simples qui s'effacent seules :
## éclats, boules de magie, anneaux, traits, colonnes de lumière, éclairs, cercles d'alerte, nombres de dégâts.

static var _mats := {}
static var _quads := {}

static func _mat_part(add: bool) -> StandardMaterial3D:
	var cle := "p%s" % add
	if _mats.has(cle): return _mats[cle]
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if add: m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.vertex_color_use_as_albedo = true
	if add: m.albedo_color = Color(1.3, 1.3, 1.3)       # lueur : un peu au-delà du blanc, pour briller en plein jour
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.albedo_texture = _point()
	m.disable_receive_shadows = true
	_mats[cle] = m
	return m

## une tache ronde et douce (texture des particules)
static func _point() -> Texture2D:
	if _mats.has("tex"): return _mats.tex
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 1)); g.set_color(1, Color(1, 1, 1, 0))
	g.add_point(0.35, Color(1, 1, 1, 0.75))
	var t := GradientTexture2D.new(); t.gradient = g; t.width = 64; t.height = 64
	t.fill = GradientTexture2D.FILL_RADIAL; t.fill_from = Vector2(0.5, 0.5); t.fill_to = Vector2(1.0, 0.5)
	_mats["tex"] = t
	return t

static func _mat_lum(c: Color, alpha := 1.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.albedo_color = Color(c.r, c.g, c.b, alpha)
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.disable_receive_shadows = true
	return m

static func _rampe(c: Color, c2: Color) -> Gradient:
	var g := Gradient.new()
	g.set_color(0, Color(c2.r, c2.g, c2.b, 0.9)); g.set_color(1, Color(c.r * 0.4, c.g * 0.4, c.b * 0.4, 0.0))
	g.add_point(0.12, Color(c.r, c.g, c.b, 0.85))
	g.add_point(0.6, Color(c.r * 0.75, c.g * 0.7, c.b * 0.7, 0.5))
	return g

static func _effacer_apres(n: Node, t: float) -> void:
	if not n.is_inside_tree(): return
	n.get_tree().create_timer(t, false).timeout.connect(func(): if is_instance_valid(n): n.queue_free())

## add : mélange additif (lueurs) ; sinon une fumée de couleur franche (les ténèbres, sombres, restent visibles)
static func particules(n: int, vie: float, taille: float, c: Color, c2: Color, add := true) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if c.get_luminance() < 0.45 and c2.get_luminance() < 0.3: add = false    # les ténèbres : une fumée sombre
	# la taille est celle du carré lui-même : l'échelle par particule n'est pas toujours appliquée aux panneaux
	var cle := snappedf(taille, 0.01)
	if not _quads.has(cle):
		var q := QuadMesh.new(); q.size = Vector2(cle, cle); _quads[cle] = q
	p.mesh = _quads[cle]
	p.material_override = _mat_part(add)
	p.amount = n; p.lifetime = vie
	p.scale_amount_min = 0.7; p.scale_amount_max = 1.25
	var cs := Curve.new(); cs.add_point(Vector2(0, 0.6)); cs.add_point(Vector2(0.25, 1.0)); cs.add_point(Vector2(1, 0.15))
	p.scale_amount_curve = cs
	p.color_ramp = _rampe(c, c2)
	p.local_coords = false
	return p

## un éclat (impact, explosion) : particules projetées et un flash de lumière
static func eclat(parent: Node, pos: Vector3, c: Color, c2: Color, n := 26, taille := 0.35, vitesse := 5.0, lumiere := 3.0) -> void:
	if parent == null or not parent.is_inside_tree(): return
	var p := particules(n, 0.55, taille, c, c2)
	p.one_shot = true; p.explosiveness = 0.92
	p.direction = Vector3.UP; p.spread = 180.0
	p.initial_velocity_min = vitesse * 0.4; p.initial_velocity_max = vitesse
	p.gravity = Vector3(0, -3.0, 0); p.damping_min = 2.0; p.damping_max = 4.0
	parent.add_child(p); p.global_position = pos; p.emitting = true
	_effacer_apres(p, 1.2)
	if lumiere > 0.0: flash(parent, pos, c, lumiere, maxf(3.0, vitesse * 1.2))

static func flash(parent: Node, pos: Vector3, c: Color, energie := 3.0, portee := 6.0, duree := 0.35) -> void:
	var l := OmniLight3D.new(); l.light_color = c; l.light_energy = energie; l.omni_range = portee
	l.shadow_enabled = false
	parent.add_child(l); l.global_position = pos
	var tw := l.create_tween(); tw.tween_property(l, "light_energy", 0.0, duree)
	tw.tween_callback(l.queue_free)

## une boule de magie (le projectile la déplace) : cœur lumineux, halo et traînée
static func boule(parent: Node, c: Color, c2: Color, taille := 0.35) -> Node3D:
	var n := Node3D.new(); parent.add_child(n)
	var mi := MeshInstance3D.new(); var sm := SphereMesh.new(); sm.radius = taille * 0.5; sm.height = taille; sm.radial_segments = 12; sm.rings = 6
	mi.mesh = sm; mi.material_override = _mat_lum(c2.lerp(Color.WHITE, 0.3)); mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.add_child(mi)
	var halo := particules(18, 0.25, taille * 2.2, c, c2, true)
	halo.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE; halo.emission_sphere_radius = taille * 0.3
	halo.initial_velocity_max = 0.3; halo.gravity = Vector3.ZERO; halo.local_coords = true
	n.add_child(halo)
	var trainee := particules(40, 0.5, taille * 1.3, c, c2)
	trainee.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE; trainee.emission_sphere_radius = taille * 0.4
	trainee.initial_velocity_max = 0.6; trainee.gravity = Vector3(0, 0.6, 0)
	n.add_child(trainee)
	var l := OmniLight3D.new(); l.light_color = c; l.light_energy = 2.0; l.omni_range = 5.0
	n.add_child(l)
	return n

## un anneau qui s'élargit au sol (onde de choc)
static func anneau(parent: Node, pos: Vector3, rayon: float, c: Color, duree := 0.5, epaisseur := 0.35) -> void:
	var mi := MeshInstance3D.new(); var tm := TorusMesh.new()
	tm.inner_radius = 1.0 - epaisseur * 0.3; tm.outer_radius = 1.0; tm.rings = 48; tm.ring_segments = 6
	mi.mesh = tm; var m := _mat_lum(c, 0.9); mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi); mi.global_position = pos + Vector3(0, 0.15, 0)
	mi.scale = Vector3(0.2, 0.25, 0.2)
	var tw := mi.create_tween().set_parallel(true)
	tw.tween_property(mi, "scale", Vector3(rayon, 0.6, rayon), duree).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tw.tween_property(m, "albedo_color:a", 0.0, duree).set_ease(Tween.EASE_IN)
	tw.chain().tween_callback(mi.queue_free)

## un tourbillon autour d'un point (zone) : particules qui montent en tournant
static func tourbillon(parent: Node, pos: Vector3, rayon: float, c: Color, c2: Color, duree := 1.2, n := 200) -> void:
	var p := particules(n, 0.85, 0.55, c, c2)
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	p.emission_ring_axis = Vector3.UP; p.emission_ring_radius = rayon; p.emission_ring_inner_radius = rayon * 0.6; p.emission_ring_height = 0.3
	p.direction = Vector3.UP; p.spread = 12.0
	p.initial_velocity_min = 3.5; p.initial_velocity_max = 7.0
	p.tangential_accel_min = 26.0; p.tangential_accel_max = 36.0
	p.radial_accel_min = -4.0; p.radial_accel_max = -1.0
	p.gravity = Vector3(0, 2.0, 0)
	# des braises fines, plus vives, qui montent en tournant
	var b := particules(n / 2, 0.6, 0.16, c2, c2.lerp(Color.WHITE, 0.4))
	b.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	b.emission_ring_axis = Vector3.UP; b.emission_ring_radius = rayon * 0.9; b.emission_ring_inner_radius = rayon * 0.3; b.emission_ring_height = 0.5
	b.direction = Vector3.UP; b.spread = 25.0; b.initial_velocity_min = 5.0; b.initial_velocity_max = 9.0
	b.tangential_accel_min = 30.0; b.tangential_accel_max = 40.0; b.gravity = Vector3(0, 1.0, 0)
	parent.add_child(b); b.global_position = pos; b.emitting = true
	parent.get_tree().create_timer(duree, false).timeout.connect(func(): if is_instance_valid(b): b.emitting = false)
	_effacer_apres(b, duree + 1.0)
	parent.add_child(p); p.global_position = pos; p.emitting = true
	parent.get_tree().create_timer(duree, false).timeout.connect(func(): if is_instance_valid(p): p.emitting = false)
	_effacer_apres(p, duree + 1.2)
	flash(parent, pos + Vector3(0, 1.5, 0), c, 4.0, rayon * 2.0, duree)

## un trait de lumière de a à b (rayon, lame, éclair droit)
static func faisceau(parent: Node, a: Vector3, b: Vector3, c: Color, largeur := 0.35, duree := 0.3) -> void:
	var d := b - a
	if d.length() < 0.05: return
	var mi := MeshInstance3D.new(); var cm := CylinderMesh.new()
	cm.top_radius = largeur * 0.5; cm.bottom_radius = largeur * 0.5; cm.height = 1.0; cm.radial_segments = 10; cm.rings = 1
	mi.mesh = cm; var m := _mat_lum(c, 0.95); mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	var y := d.normalized()
	var x := y.cross(Vector3.UP if absf(y.y) < 0.95 else Vector3.RIGHT).normalized()
	var z := x.cross(y)
	mi.global_transform = Transform3D(Basis(x, y * d.length(), z), (a + b) * 0.5)
	var tw := mi.create_tween().set_parallel(true)
	tw.tween_property(m, "albedo_color:a", 0.0, duree).set_ease(Tween.EASE_IN)
	tw.tween_property(mi, "scale:x", 0.2, duree); tw.tween_property(mi, "scale:z", 0.2, duree)
	tw.chain().tween_callback(mi.queue_free)
	# étincelles le long du trait
	var p := particules(int(clampf(d.length() * 4.0, 8, 60)), 0.5, largeur * 1.2, c, c.lerp(Color.WHITE, 0.6), true)
	p.one_shot = true; p.explosiveness = 0.85
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX; p.emission_box_extents = Vector3(0.1, d.length() * 0.5, 0.1)
	p.spread = 180.0; p.initial_velocity_min = 0.5; p.initial_velocity_max = 2.5; p.gravity = Vector3.ZERO
	parent.add_child(p); p.global_transform = Transform3D(Basis(x, y, z), (a + b) * 0.5); p.emitting = true
	_effacer_apres(p, 1.0)

## un éclair en zigzag de a à b
static func eclair(parent: Node, a: Vector3, b: Vector3, c: Color, duree := 0.25) -> void:
	var n := 7
	var prec := a
	var d := b - a
	var cote := d.cross(Vector3.UP).normalized() if absf(d.normalized().y) < 0.95 else Vector3.RIGHT
	var haut := cote.cross(d.normalized()).normalized()
	for i in range(1, n + 1):
		var t := float(i) / float(n)
		var p := a + d * t
		if i < n: p += cote * randf_range(-0.6, 0.6) * d.length() * 0.06 + haut * randf_range(-0.5, 0.5) * d.length() * 0.05
		faisceau(parent, prec, p, c, 0.12, duree)
		prec = p
	flash(parent, b, c, 5.0, 10.0, duree)

## une colonne de lumière qui tombe du ciel (grande frappe)
static func colonne(parent: Node, pos: Vector3, rayon: float, c: Color, c2: Color, duree := 0.6) -> void:
	var mi := MeshInstance3D.new(); var cm := CylinderMesh.new()
	cm.top_radius = rayon * 0.35; cm.bottom_radius = rayon * 0.55; cm.height = 30.0; cm.radial_segments = 16; cm.rings = 1
	mi.mesh = cm; var m := _mat_lum(c2.lerp(c, 0.4), 0.85); mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi); mi.global_position = pos + Vector3(0, 15.0, 0)
	mi.scale = Vector3(0.3, 1.0, 0.3)
	var tw := mi.create_tween().set_parallel(true)
	tw.tween_property(mi, "scale", Vector3(1.2, 1.0, 1.2), duree * 0.4).set_ease(Tween.EASE_OUT)
	tw.tween_property(m, "albedo_color:a", 0.0, duree).set_delay(duree * 0.3)
	tw.chain().tween_callback(mi.queue_free)
	eclat(parent, pos + Vector3(0, 0.5, 0), c, c2, 60, 0.9, 11.0, 8.0)
	anneau(parent, pos, rayon, c, 0.6, 0.3)

## un cercle rouge au sol : un grand coup va tomber là (on a le temps de s'écarter)
static func alerte(parent: Node, pos: Vector3, rayon: float, duree: float) -> void:
	var mi := MeshInstance3D.new(); var cm := CylinderMesh.new()
	cm.top_radius = 1.0; cm.bottom_radius = 1.0; cm.height = 0.05; cm.radial_segments = 40; cm.rings = 1
	mi.mesh = cm
	var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.albedo_color = Color(1.0, 0.12, 0.05, 0.18)
	m.no_depth_test = false; m.render_priority = 1
	mi.material_override = m; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi); mi.global_position = pos + Vector3(0, 0.08, 0)
	mi.scale = Vector3(rayon * 0.1, 1.0, rayon * 0.1)
	var tw := mi.create_tween().set_parallel(true)
	tw.tween_property(mi, "scale", Vector3(rayon, 1.0, rayon), duree * 0.85).set_ease(Tween.EASE_OUT)
	tw.tween_property(m, "albedo_color:a", 0.42, duree)
	tw.chain().tween_callback(mi.queue_free)
	var bord := MeshInstance3D.new(); var tm := TorusMesh.new(); tm.inner_radius = 0.96; tm.outer_radius = 1.0; tm.rings = 48; tm.ring_segments = 4
	bord.mesh = tm; bord.material_override = _mat_lum(Color(1.0, 0.25, 0.1), 0.9)
	parent.add_child(bord); bord.global_position = pos + Vector3(0, 0.1, 0); bord.scale = Vector3(rayon, 0.3, rayon)
	_effacer_apres(bord, duree)

## un nombre qui monte et s'efface (dégâts, soins, joyaux, « Esquivé ! »)
static func nombre(parent: Node, pos: Vector3, texte: String, c: Color, gros := false) -> void:
	var l := Label3D.new(); l.text = texte
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED; l.no_depth_test = true; l.fixed_size = true
	l.pixel_size = 0.0011 if gros else 0.0008
	l.font_size = 64; l.outline_size = 14
	l.modulate = c; l.outline_modulate = Color(0.05, 0.02, 0.02, 0.9)
	if _mats.has("police"): l.font = _mats.police
	else:
		var f: Font = load("res://assets/fonts/AlegreyaSans-Bold.ttf")
		_mats["police"] = f; l.font = f
	l.render_priority = 3
	parent.add_child(l)
	l.global_position = pos + Vector3(randf_range(-0.3, 0.3), 0.0, randf_range(-0.3, 0.3))
	var tw := l.create_tween().set_parallel(true)
	tw.tween_property(l, "global_position:y", l.global_position.y + 1.3, 0.9).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tw.tween_property(l, "modulate:a", 0.0, 0.35).set_delay(0.6)
	tw.tween_property(l, "outline_modulate:a", 0.0, 0.35).set_delay(0.6)
	tw.chain().tween_callback(l.queue_free)

## l'anneau qui tourne sous la cible verrouillée
static func marque_cible(parent: Node) -> MeshInstance3D:
	var mi := MeshInstance3D.new(); var tm := TorusMesh.new()
	tm.inner_radius = 0.9; tm.outer_radius = 1.0; tm.rings = 40; tm.ring_segments = 4
	mi.mesh = tm; mi.material_override = _mat_lum(Color(1.0, 0.78, 0.3), 0.85)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi
