extends Node3D
## Photographie chaque variante d'arbre sous 64 angles (grille hémi-octaédrique 8 x 8) :
## couleur + couverture, puis normale + occlusion. Les planches vont dans /tmp/imp ;
## tools/arbres/atlas.py les réduit, les nettoie et les empile pour le jeu.
## (Outil : exclu de l'exportation.)

const G := 8
const F := 256
var vps := []

func _hemi_oct_dec(e: Vector2) -> Vector3:
	var t := Vector2(e.x + e.y, e.x - e.y) * 0.5
	return Vector3(t.x, 1.0 - absf(t.x) - absf(t.y), t.y).normalized()

func _ready() -> void:
	Foret.load_data()
	var out_dir := "/tmp/imp"
	DirAccess.make_dir_recursive_absolute(out_dir)
	var world := World3D.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_CLEAR_COLOR
	env.background_color = Color(0, 0, 0, 0)
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_DISABLED
	env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	world.environment = env
	for j in G:
		for i in G:
			var vp := SubViewport.new()
			vp.size = Vector2i(F, F)
			vp.transparent_bg = true
			vp.own_world_3d = false
			vp.world_3d = world
			vp.msaa_3d = Viewport.MSAA_DISABLED
			vp.use_taa = false
			vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED
			vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
			var cam := Camera3D.new()
			cam.projection = Camera3D.PROJECTION_ORTHOGONAL
			vp.add_child(cam)
			add_child(vp)
			cam.current = true
			vps.append([vp, cam, i, j])
	# vérification : une valeur « linéaire » 0,214 doit revenir à 128 dans l'image
	var test := MeshInstance3D.new()
	var qm := QuadMesh.new(); qm.size = Vector2(100, 100)
	test.mesh = qm
	var tm := StandardMaterial3D.new(); tm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	tm.albedo_color = Color(0.5, 0.5, 0.5)    # couleur sRGB 0,5 -> linéaire 0,214
	test.material_override = tm
	(vps[0][0] as Node).add_child(test)
	var c0: Camera3D = vps[0][1]
	c0.global_transform = Transform3D(Basis.IDENTITY, Vector3(0, 0, 10)); c0.size = 10.0
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var px := (vps[0][0] as SubViewport).get_texture().get_image().get_pixel(F / 2, F / 2)
	print("vérification sRGB : ", px, " (attendu 0,5)")
	test.queue_free()

	var mi := MeshInstance3D.new()
	(vps[0][0] as Node).add_child(mi)
	var sh: Shader = load("res://shaders/arbre_cuisson.gdshader")
	var mats := []
	for e in Foret.ESPECES: mats.append(Foret.materiaux(e, sh, {}))
	var only := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--seul="): only = a.substr(7)
	for v in Foret.meta.variantes:
		if only != "" and not String(v.nom).begins_with(only): continue
		if only == "" and FileAccess.file_exists("%s/%s_1.png" % [out_dir, v.nom]): continue   # déjà cuit
		var mesh: ArrayMesh = load("res://assets/arbres/%s_l0.res" % v.nom)
		mi.mesh = mesh
		var ms: Array = mats[int(v.espece)]
		var cen := Vector3(v.centre[0], v.centre[1], v.centre[2])
		var R := float(v.rayon)
		for e in vps:
			var ex := float(e[2]) / (G - 1) * 2.0 - 1.0
			var ey := float(e[3]) / (G - 1) * 2.0 - 1.0
			var D := _hemi_oct_dec(Vector2(ex, ey))
			var up := Vector3(0, 0, -1) if D.y > 0.999 else Vector3.UP
			var cam: Camera3D = e[1]
			cam.size = 2.0 * R
			cam.near = 0.05
			cam.far = 6.0 * R
			cam.global_transform = Transform3D(Basis.looking_at(-D, up), cen + D * 3.0 * R)
		for passe in 2:
			for m in ms: (m as ShaderMaterial).set_shader_parameter("passe", passe)
			mi.set_surface_override_material(0, ms[0])
			mi.set_surface_override_material(1, ms[1])
			await RenderingServer.frame_post_draw
			await RenderingServer.frame_post_draw
			var atlas := Image.create(G * F, G * F, false, Image.FORMAT_RGBA8)
			for e in vps:
				var im: Image = (e[0] as SubViewport).get_texture().get_image()
				im.convert(Image.FORMAT_RGBA8)
				atlas.blit_rect(im, Rect2i(0, 0, F, F), Vector2i(int(e[2]) * F, int(e[3]) * F))
			atlas.save_png("%s/%s_%d.png" % [out_dir, v.nom, passe])
		print("cuit : ", v.nom)
	get_tree().quit()
