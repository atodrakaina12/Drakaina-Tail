class_name Maps
## Mini-carte (en haut à droite) et grande carte du monde (touche M), dessinées à partir
## de la carte de la 1.5.0 : villes, villages, quais, diligences, objectif et position du joueur.

const W_M := 16400.0
const H_M := 17800.0
static var tex: Texture2D

static func map_tex() -> Texture2D:
	if tex == null: tex = load("res://assets/world/carte.jpg")
	return tex

static func to_uv(x: float, z: float) -> Vector2:
	return Vector2((x - WD.X0) / W_M, (z - WD.Z0) / H_M)


class MiniMap extends Control:
	var range_m := 190.0
	var player := Vector3.ZERO
	var facing := 0.0
	var cam_yaw := 0.0
	var target: Variant = null
	var marks := []          # [Vector3, couleur, texte]
	var mat: ShaderMaterial
	var font: Font

	func _ready():
		custom_minimum_size = Vector2(230, 230)
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		mat = ShaderMaterial.new()
		var sh := Shader.new()
		sh.code = """shader_type canvas_item;
uniform sampler2D map_tex : filter_linear_mipmap;
uniform vec2 center_uv;
uniform vec2 half_uv;
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	if (r > 1.0) discard;
	vec3 c = texture(map_tex, center_uv + p * half_uv).rgb;
	c = mix(c, vec3(0.05, 0.03, 0.08), smoothstep(0.86, 1.0, r) * 0.35);
	float ring = smoothstep(0.92, 0.95, r) - smoothstep(0.985, 1.0, r);
	c = mix(c, vec3(0.96, 0.8, 0.42), ring);
	COLOR = vec4(c, 1.0);
}"""
		mat.shader = sh
		mat.set_shader_parameter("map_tex", Maps.map_tex())
		var bg := ColorRect.new(); bg.set_anchors_preset(Control.PRESET_FULL_RECT)
		bg.material = mat; bg.show_behind_parent = true; bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(bg)
		font = ThemeDB.fallback_font

	func set_state(p: Vector3, f: float, yaw: float, tgt: Variant):
		player = p; facing = f; cam_yaw = yaw; target = tgt
		mat.set_shader_parameter("center_uv", Maps.to_uv(p.x, p.z))
		mat.set_shader_parameter("half_uv", Vector2(range_m / Maps.W_M, range_m / Maps.H_M))
		queue_redraw()

	func _w2s(w: Vector3) -> Vector2:
		var c := size * 0.5
		return c + Vector2(w.x - player.x, w.z - player.z) / range_m * c.x

	func _draw():
		var c := size * 0.5
		var R := c.x
		# noms des villes proches
		for t in WD.towns:
			var d := Vector2(t.x - player.x, t.z - player.z)
			if d.length() < range_m * 0.85 and d.length() > 12.0:
				var s := _w2s(Vector3(t.x, 0, t.z))
				draw_string(font, s + Vector2(-40, 4), String(t.n).split(",")[0], HORIZONTAL_ALIGNMENT_CENTER, 80, 11, Color(1, 1, 1, 0.9))
		for m in marks:
			var p: Vector3 = m[0]
			var d2 := Vector2(p.x - player.x, p.z - player.z)
			if d2.length() < range_m * 0.95:
				var s := _w2s(p)
				draw_circle(s, 4.0, Color(0, 0, 0, 0.6))
				draw_circle(s, 3.0, m[1])
		# objectif (au bord si trop loin)
		if target != null:
			var tp: Vector3 = target
			var d3 := Vector2(tp.x - player.x, tp.z - player.z)
			var s2 := c + d3 / range_m * R
			if d3.length() > range_m * 0.86: s2 = c + d3.normalized() * R * 0.86
			_star(s2, 8.0, Color(1.0, 0.82, 0.3))
		# champ de vision de la caméra
		var fwd := Vector2(-sin(cam_yaw), -cos(cam_yaw))
		var a1 := fwd.rotated(-0.55) * 46.0; var a2 := fwd.rotated(0.55) * 46.0
		draw_colored_polygon(PackedVector2Array([c, c + a1, c + a2]), Color(1, 1, 1, 0.13))
		# flèche du joueur
		var dir := Vector2(sin(facing), cos(facing))
		var side := Vector2(-dir.y, dir.x)
		var pts := PackedVector2Array([c + dir * 10.0, c - dir * 6.0 + side * 6.5, c - dir * 2.5, c - dir * 6.0 - side * 6.5])
		draw_colored_polygon(pts, Color(1.0, 0.86, 0.35))
		draw_polyline(PackedVector2Array([pts[0], pts[1], pts[2], pts[3], pts[0]]), Color(0.2, 0.1, 0.05), 1.5)
		# nord
		draw_string(font, Vector2(c.x - 5, 18), "N", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(1, 0.9, 0.6))

	func _star(s: Vector2, r: float, col: Color):
		var pts := PackedVector2Array()
		for i in 10:
			var a := TAU * i / 10.0 - PI * 0.5
			pts.append(s + Vector2(cos(a), sin(a)) * (r if i % 2 == 0 else r * 0.45))
		draw_colored_polygon(pts, col)
		draw_polyline(pts + PackedVector2Array([pts[0]]), Color(0.25, 0.12, 0.02), 1.2)


class BigMap extends Control:
	var zoom := 1.0           # 1 = tout le monde visible en hauteur
	var center := Vector2(0.5, 0.5)
	var player := Vector3.ZERO
	var facing := 0.0
	var target: Variant = null
	var dragging := false
	var font: Font
	var coach_towns := {}
	var docks := []
	signal closed

	func _ready():
		set_anchors_preset(Control.PRESET_FULL_RECT)
		mouse_filter = Control.MOUSE_FILTER_STOP
		font = ThemeDB.fallback_font

	func open_at(p: Vector3, f: float, tgt: Variant):
		if coach_towns.is_empty():
			for n in WD.d.npcs:
				if n.has("coach") and n.town != null: coach_towns[n.town] = true
			for dk in WD.d.docks: docks.append(Vector3(dk.lx, 0, dk.lz))
		player = p; facing = f; target = tgt
		center = Maps.to_uv(p.x, p.z)
		zoom = 5.0
		position = Vector2.ZERO
		size = get_viewport_rect().size
		visible = true
		queue_redraw()

	func _notification(what: int) -> void:
		if what == NOTIFICATION_RESIZED or what == NOTIFICATION_VISIBILITY_CHANGED: queue_redraw()

	func _view_rect() -> Rect2:
		# rectangle (en uv de carte) affiché
		var hpx := size.y
		var aspect := size.x / maxf(size.y, 1.0)
		var vh := 1.0 / zoom
		var vw := vh * aspect * (Maps.H_M / Maps.W_M)
		return Rect2(center - Vector2(vw, vh) * 0.5, Vector2(vw, vh))

	func _uv2s(uv: Vector2) -> Vector2:
		var r := _view_rect()
		return (uv - r.position) / r.size * size

	func _w2s(x: float, z: float) -> Vector2:
		return _uv2s(Maps.to_uv(x, z))

	func _gui_input(e: InputEvent):
		if e is InputEventMouseButton:
			var mb := e as InputEventMouseButton
			if mb.button_index == MOUSE_BUTTON_WHEEL_UP and mb.pressed: _zoom_at(mb.position, 1.2)
			elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN and mb.pressed: _zoom_at(mb.position, 1.0 / 1.2)
			elif mb.button_index == MOUSE_BUTTON_LEFT: dragging = mb.pressed
			elif mb.button_index == MOUSE_BUTTON_RIGHT and mb.pressed: closed.emit()
			accept_event()
		elif e is InputEventMouseMotion and dragging:
			var r := _view_rect()
			center -= (e as InputEventMouseMotion).relative / size * r.size
			center = center.clamp(Vector2.ZERO, Vector2.ONE)
			queue_redraw()
			accept_event()

	func _zoom_at(sp: Vector2, k: float):
		var r := _view_rect()
		var uv := r.position + sp / size * r.size
		zoom = clampf(zoom * k, 0.9, 40.0)
		var r2 := _view_rect()
		center += uv - (r2.position + sp / size * r2.size)
		queue_redraw()

	func _draw():
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.03, 0.08, 0.16))
		var r := _view_rect()
		var t := Maps.map_tex()
		var ts := Vector2(t.get_width(), t.get_height())
		# partie visible de la carte
		var src := Rect2(r.position * ts, r.size * ts)
		var clip := src.intersection(Rect2(Vector2.ZERO, ts))
		if clip.size.x > 0 and clip.size.y > 0:
			var a := (clip.position / ts - r.position) / r.size * size
			var b := (clip.end / ts - r.position) / r.size * size
			draw_texture_rect_region(t, Rect2(a, b - a), clip)
		# villes et villages (les plus grandes d'abord, sans chevauchement des noms)
		var fs := int(clampf(10.0 + zoom * 0.6, 11.0, 18.0))
		var order := WD.towns.duplicate()
		order.sort_custom(func(a1, b1): return float(a1.r) > float(b1.r))
		var used := []
		if zoom > 2.5:
			for dk in docks:
				var s3 := _w2s(dk.x, dk.z)
				var dm := PackedVector2Array([s3 + Vector2(0, -5), s3 + Vector2(5, 0), s3 + Vector2(0, 5), s3 + Vector2(-5, 0)])
				draw_colored_polygon(dm, Color(0.55, 0.85, 1.0))
				draw_polyline(dm + PackedVector2Array([dm[0]]), Color(0.05, 0.15, 0.3), 1.2)
		for tw in order:
			var s := _w2s(tw.x, tw.z)
			if s.x < -100 or s.y < -50 or s.x > size.x + 100 or s.y > size.y + 50: continue
			var big: bool = not tw.get("vil", false) and float(tw.r) >= 46.0
			if not big and zoom < 3.0: continue
			var col := Color(1.0, 0.92, 0.7) if big else Color(0.92, 0.95, 1.0)
			draw_circle(s, 4.5 if big else 3.0, Color(0.15, 0.08, 0.04))
			draw_circle(s, 3.3 if big else 2.2, col)
			if coach_towns.has(tw.id):
				draw_rect(Rect2(s + Vector2(-3, 6), Vector2(6, 4)), Color(0.4, 0.75, 1.0))
			var nm := String(tw.n).split(",")[0]
			var f2 := fs if big else fs - 2
			var tsz := font.get_string_size(nm, HORIZONTAL_ALIGNMENT_LEFT, -1, f2)
			var rect := Rect2(s + Vector2(7, -4 - tsz.y * 0.8), tsz)
			var clash := false
			for u in used:
				if (u as Rect2).intersects(rect): clash = true; break
			if clash: continue
			used.append(rect.grow(2.0))
			draw_string_outline(font, s + Vector2(7, -4), nm, HORIZONTAL_ALIGNMENT_LEFT, -1, f2, 5, Color(0, 0, 0, 0.8))
			draw_string(font, s + Vector2(7, -4), nm, HORIZONTAL_ALIGNMENT_LEFT, -1, f2, col)
		if target != null:
			var tp: Vector3 = target
			var s4 := _w2s(tp.x, tp.z)
			draw_circle(s4, 9.0, Color(0.25, 0.12, 0.02))
			draw_circle(s4, 7.0, Color(1.0, 0.82, 0.3))
		var ps := _w2s(player.x, player.z)
		var dir := Vector2(sin(facing), cos(facing)); var side := Vector2(-dir.y, dir.x)
		var pts := PackedVector2Array([ps + dir * 13.0, ps - dir * 8.0 + side * 8.5, ps - dir * 3.0, ps - dir * 8.0 - side * 8.5])
		draw_colored_polygon(pts, Color(1.0, 0.3, 0.25))
		draw_polyline(pts + PackedVector2Array([pts[0]]), Color.WHITE, 2.0)
		var hint := "Molette : zoom · Glisser : déplacer · M ou clic droit : fermer"
		draw_string_outline(font, Vector2(20, size.y - 20), hint, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, 5, Color(0, 0, 0, 0.8))
		draw_string(font, Vector2(20, size.y - 20), hint, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(1, 1, 1, 0.85))
