class_name CarteRoyaume extends Control
## La carte du royaume (M) : molette ou + / − pour zoomer, glisser pour se déplacer, clic pour s'y rendre.
## Le fond (4096 px) n'a pas de noms : la carte les écrit elle-même, nets à tous les zooms,
## et en montre davantage quand on zoome (villages, guildes, lieux remarquables).

signal aller(x: float, z: float)        # un clic (sans glisser) sur la carte : se rendre là

const ZOOM_MAX := 10.0
const MARGE := Vector4(36, 64, 36, 40)  # gauche, haut, droite, bas

var tex: Texture2D
var zoom := 1.0
var centre := Vector2(0.5, 0.5)          # point de la carte (0..1) au milieu de la vue
var joueur := Vector3.ZERO
var cap := 0.0                           # direction du joueur (comme player.facing)
var secrets: Array = []        # les lieux secrets trouvés
var marques: Array = []                  # [[Vector3 monde, Color, texte], …] (quêtes)
var vue: Control
var _noms := {}                          # régions et mers (assets/ui/carte_noms.json)
var _appui := Vector2.INF
var _glisse := false
var _centre0 := Vector2.ZERO
var _f_texte: Font
var _f_gras: Font
var _f_cinzel: Font
var _f_titre: Font
var _zoom_lbl: Label

func setup(fond: Texture2D) -> void:
	tex = fond
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_f_texte = StyleUI.police("texte"); _f_gras = StyleUI.police("gras"); _f_cinzel = StyleUI.police("cinzel"); _f_titre = StyleUI.police("titre2")
	if FileAccess.file_exists("res://assets/ui/carte_noms.json"):
		var d = JSON.parse_string(FileAccess.get_file_as_string("res://assets/ui/carte_noms.json"))
		if d is Dictionary: _noms = d
	var bg := ColorRect.new(); bg.color = Color(0.02, 0.03, 0.06, 0.94)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	vue = Control.new(); vue.name = "Vue"
	add_child(vue)
	vue.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	vue.offset_left = MARGE.x; vue.offset_top = MARGE.y; vue.offset_right = -MARGE.z; vue.offset_bottom = -MARGE.w
	vue.clip_contents = true
	vue.mouse_filter = Control.MOUSE_FILTER_STOP
	vue.draw.connect(_dessiner)
	vue.gui_input.connect(_entree)
	vue.resized.connect(func(): _borner(); vue.queue_redraw())
	var t := StyleUI.titre("Carte du royaume de Fiora", 26)
	t.position = Vector2(MARGE.x + 4, 12); t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(t)
	var aide := StyleUI.etiquette("Molette ou + / − : zoomer  ·  glisser : se déplacer  ·  clic : s'y rendre  ·  M ou Échap : fermer", 17, StyleUI.TEXTE_DOUX)
	aide.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(aide)
	aide.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT); aide.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	aide.offset_right = -MARGE.z - 4; aide.offset_left = aide.offset_right - 900; aide.offset_top = 22
	aide.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	# boutons en bas à droite, sur la carte
	var boite := HBoxContainer.new(); boite.add_theme_constant_override("separation", 8)
	add_child(boite)
	boite.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT); boite.grow_horizontal = Control.GROW_DIRECTION_BEGIN; boite.grow_vertical = Control.GROW_DIRECTION_BEGIN
	boite.offset_right = -MARGE.z - 14; boite.offset_bottom = -MARGE.w - 14
	_zoom_lbl = StyleUI.etiquette("×1", 18, StyleUI.OR_CLAIR, "gras")
	_zoom_lbl.custom_minimum_size = Vector2(54, 0); _zoom_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_zoom_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	boite.add_child(_zoom_lbl)
	for b in [["−", func(): zoomer(1.0 / 1.6, vue.size * 0.5)], ["+", func(): zoomer(1.6, vue.size * 0.5)], ["Moi", func(): recentrer()], ["Tout", func(): tout_voir()]]:
		var bt := StyleUI.bouton(String(b[0]), false, 20)
		bt.alignment = HORIZONTAL_ALIGNMENT_CENTER
		bt.custom_minimum_size = Vector2(52 if String(b[0]).length() == 1 else 76, 44)
		bt.focus_mode = Control.FOCUS_NONE
		bt.pressed.connect(b[1])
		boite.add_child(bt)

## à l'ouverture : la position du joueur, les quêtes ; on garde le zoom, centré sur le joueur
func ouvrir(p: Vector3, direction: float, ms: Array) -> void:
	joueur = p; cap = direction; marques = ms
	if zoom > 1.01: centre = monde_vers_uv(p.x, p.z)
	_borner(); _maj_zoom()
	vue.queue_redraw()

func maj(p: Vector3, direction: float, ms: Array) -> void:
	if p.distance_to(joueur) < 0.5 and absf(direction - cap) < 0.01 and ms.size() == marques.size(): return
	joueur = p; cap = direction; marques = ms
	vue.queue_redraw()

# ---------------------------------------------------------------- géométrie
func _cote() -> float:
	return maxf(minf(vue.size.x, vue.size.y), 64.0) * zoom

func _origine() -> Vector2:
	return vue.size * 0.5 - centre * _cote()

static func monde_vers_uv(x: float, z: float) -> Vector2:
	return Vector2((x + WD.HALF) / WD.WORLD, (z + WD.HALF) / WD.WORLD)

func uv_vers_vue(uv: Vector2) -> Vector2:
	return _origine() + uv * _cote()

func vue_vers_uv(p: Vector2) -> Vector2:
	return (p - _origine()) / _cote()

## le cadre reste couvert par la carte quand elle est plus grande que lui ; sinon elle est centrée
func _borner() -> void:
	if vue == null: return
	var s := _cote()
	for k in 2:
		var cote_vue: float = vue.size[k]
		if s <= cote_vue: centre[k] = 0.5
		else: centre[k] = clampf(centre[k], cote_vue * 0.5 / s, 1.0 - cote_vue * 0.5 / s)

func zoomer(facteur: float, autour: Vector2) -> void:
	var uv := vue_vers_uv(autour)
	var z := clampf(zoom * facteur, 1.0, ZOOM_MAX)
	if is_equal_approx(z, zoom): return
	zoom = z
	centre = uv - (autour - vue.size * 0.5) / _cote()
	_borner(); _maj_zoom()
	vue.queue_redraw()

func recentrer() -> void:
	if zoom < 3.0: zoom = 3.0
	centre = monde_vers_uv(joueur.x, joueur.z)
	_borner(); _maj_zoom(); vue.queue_redraw()

func tout_voir() -> void:
	zoom = 1.0; centre = Vector2(0.5, 0.5); _maj_zoom(); vue.queue_redraw()

func _maj_zoom() -> void:
	if _zoom_lbl: _zoom_lbl.text = "×%s" % (str(snappedf(zoom, 0.1)) if zoom < 10.0 else str(roundi(zoom)))

# ---------------------------------------------------------------- souris et clavier
func _entree(e: InputEvent) -> void:
	if e is InputEventMouseButton:
		var b := e as InputEventMouseButton
		if b.pressed and b.button_index == MOUSE_BUTTON_WHEEL_UP: zoomer(1.25, b.position); accept_event()
		elif b.pressed and b.button_index == MOUSE_BUTTON_WHEEL_DOWN: zoomer(1.0 / 1.25, b.position); accept_event()
		elif b.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT, MOUSE_BUTTON_MIDDLE]:
			if b.pressed:
				_appui = b.position; _centre0 = centre; _glisse = b.button_index != MOUSE_BUTTON_LEFT
			else:
				if not _glisse and _appui != Vector2.INF and b.button_index == MOUSE_BUTTON_LEFT:
					var uv := vue_vers_uv(b.position)
					if uv.x >= 0.0 and uv.y >= 0.0 and uv.x <= 1.0 and uv.y <= 1.0:
						aller.emit(uv.x * WD.WORLD - WD.HALF, uv.y * WD.WORLD - WD.HALF)
				_appui = Vector2.INF; _glisse = false
			accept_event()
	elif e is InputEventMouseMotion and _appui != Vector2.INF:
		var m := e as InputEventMouseMotion
		if (m.position - _appui).length() > 6.0: _glisse = true
		if _glisse:
			centre = _centre0 - (m.position - _appui) / _cote()
			_borner(); vue.queue_redraw()
		accept_event()
	elif e is InputEventMagnifyGesture:
		zoomer((e as InputEventMagnifyGesture).factor, (e as InputEventMagnifyGesture).position)
	elif e is InputEventPanGesture:
		centre += (e as InputEventPanGesture).delta * 12.0 / _cote()
		_borner(); vue.queue_redraw()

func _input(e: InputEvent) -> void:
	if not visible or not (e is InputEventKey) or not e.pressed: return
	var k := (e as InputEventKey).physical_keycode
	var kl := (e as InputEventKey).keycode
	if k in [KEY_EQUAL, KEY_KP_ADD] or kl == KEY_PLUS: zoomer(1.4, vue.size * 0.5); get_viewport().set_input_as_handled()
	elif k in [KEY_MINUS, KEY_KP_SUBTRACT, KEY_6] and kl in [KEY_MINUS, KEY_KP_SUBTRACT]: zoomer(1.0 / 1.4, vue.size * 0.5); get_viewport().set_input_as_handled()

func _process(delta: float) -> void:
	if not visible: return
	# flèches ou ZQSD : la carte défile
	var d := Vector2.ZERO
	if Input.is_physical_key_pressed(KEY_LEFT) or Input.is_physical_key_pressed(KEY_A): d.x -= 1.0
	if Input.is_physical_key_pressed(KEY_RIGHT) or Input.is_physical_key_pressed(KEY_D): d.x += 1.0
	if Input.is_physical_key_pressed(KEY_UP) or Input.is_physical_key_pressed(KEY_W): d.y -= 1.0
	if Input.is_physical_key_pressed(KEY_DOWN) or Input.is_physical_key_pressed(KEY_S): d.y += 1.0
	if d != Vector2.ZERO and zoom > 1.01:
		centre += d.normalized() * 520.0 * delta / _cote()
		_borner(); vue.queue_redraw()

# ---------------------------------------------------------------- dessin
func _texte(pos: Vector2, t: String, f: Font, taille: int, c: Color, contour: Color, ep := 4, centre_x := true) -> Rect2:
	if f == null: f = ThemeDB.fallback_font
	var w := f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, taille).x
	var p := pos - Vector2(w * 0.5 if centre_x else 0.0, 0.0)
	if ep > 0: vue.draw_string_outline(f, p, t, HORIZONTAL_ALIGNMENT_LEFT, -1, taille, ep, contour)
	vue.draw_string(f, p, t, HORIZONTAL_ALIGNMENT_LEFT, -1, taille, c)
	return Rect2(p - Vector2(0, taille * 0.8), Vector2(w, taille * 1.05))

static func _espace(t: String) -> String:
	var s := ""
	for ch in t: s += ch + " "
	return s.strip_edges().replace("   ", "  ")

func _taille_texte(t: String, f: Font, taille: int) -> Vector2:
	if f == null: f = ThemeDB.fallback_font
	return Vector2(f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, taille).x, taille * 1.05)

func _dessiner() -> void:
	var s := _cote()
	var o := _origine()
	vue.draw_rect(Rect2(Vector2.ZERO, vue.size), Color(0.07, 0.17, 0.29))
	if tex: vue.draw_texture_rect(tex, Rect2(o, Vector2(s, s)), false)
	var vr := Rect2(Vector2(-200, -60), vue.size + Vector2(400, 120))
	var gros := clampf(0.85 + log(zoom) / log(2.0) * 0.12, 0.85, 1.35)    # les noms grossissent un peu avec le zoom
	# 1. les lieux d'abord (ils ont la priorité sur les noms de régions), sans chevauchement
	var pris: Array[Rect2] = []
	var ordre := {"capitale": 0, "ville": 1, "port": 1, "site": 2, "guilde": 3, "village": 4}
	var visibles := []
	for l in WD.lieux:
		var t := String(l.get("t", ""))
		if not ordre.has(t): continue
		if t == "village" and zoom < 2.2: continue
		if t == "guilde" and zoom < 2.6: continue
		if t == "site" and zoom < 1.4: continue
		var p := uv_vers_vue(monde_vers_uv(float(l.x), float(l.z)))
		if not vr.has_point(p): continue
		visibles.append([int(ordre[t]), t, p, String(l.get("n", ""))])
	visibles.sort_custom(func(a, b): return a[0] < b[0])
	var noms_lieux := []
	for v in visibles:
		var t: String = v[1]; var p: Vector2 = v[2]; var nom: String = v[3]
		var taille := int((19 if t == "capitale" else (15 if t in ["ville", "port"] else 13)) * gros)
		var f := _f_titre if t == "capitale" else (_f_gras if t in ["ville", "port"] else _f_texte)
		var dy := -12.0 if t in ["capitale", "ville", "port", "village"] else 18.0
		var ts := _taille_texte(nom, f, taille)
		var r := Rect2(p + Vector2(-ts.x * 0.5, dy - taille * 0.85), ts).grow(2.0)
		var libre := true
		for q in pris:
			if q.intersects(r): libre = false; break
		if libre:
			pris.append(r)
			noms_lieux.append([t, p, nom, f, taille, dy])
	# 2. les régions et les eaux, là où il reste de la place
	var noms_fonds := []
	for e in _noms.get("eaux", []):
		var p := uv_vers_vue(Vector2(float(e.u), float(e.v)))
		if not vr.has_point(p): continue
		var mer := bool(e.get("mer", false))
		if not mer and zoom < 2.0: continue
		var t := _espace(String(e.n).to_upper()) if mer else String(e.n)
		var f := _f_cinzel if mer else _f_texte
		var taille := int((20 if mer else 14) * gros)
		var ts := _taille_texte(t, f, taille)
		var r := Rect2(p - Vector2(ts.x * 0.5, taille * 0.85), ts)
		var libre := true
		for q in pris:
			if q.intersects(r): libre = false; break
		if not libre: continue
		pris.append(r)
		noms_fonds.append([t, p, f, taille, Color(0.82, 0.9, 0.97, 0.92) if mer else Color(0.86, 0.93, 1.0), Color(0.08, 0.2, 0.36, 0.55) if mer else Color(0.1, 0.25, 0.42, 0.85), "", 0.0])
	if zoom <= 7.0:
		for rg in _noms.get("regions", []):
			var p := uv_vers_vue(Vector2(float(rg.u), float(rg.v)))
			if not vr.has_point(p): continue
			var t := _espace(String(rg.n).to_upper())
			var taille := int(13 * gros)
			var ts := _taille_texte(t, _f_cinzel, taille)
			var r := Rect2(p - Vector2(ts.x * 0.5, taille * 0.85), ts + Vector2(0, 14 * gros if zoom >= 1.6 else 0.0)).grow(3.0)
			var libre := true
			for q in pris:
				if q.intersects(r): libre = false; break
			if not libre: continue
			pris.append(r)
			var col := Color(0.38, 0.22, 0.12, 0.92) if bool(rg.get("mont", false)) else Color(0.25, 0.17, 0.1, 0.88)
			var halo := Color(1.0, 0.98, 0.93, 0.55)
			if bool(rg.get("mer", false)): col = Color(0.93, 0.96, 0.98); halo = Color(0.08, 0.2, 0.36, 0.6)
			noms_fonds.append([t, p, _f_cinzel, taille, col, halo, ("niv. " + String(rg.lv)) if zoom >= 1.6 and String(rg.get("lv", "")) != "" else "", 15.0 * gros])
	for nf in noms_fonds:
		_texte(nf[1], nf[0], nf[2], nf[3], nf[4], nf[5], 3)
		if String(nf[6]) != "":
			_texte(nf[1] + Vector2(0, nf[7]), nf[6], _f_texte, int(12 * gros), Color(0.15, 0.15, 0.15, 0.95), Color(1, 1, 1, 0.6), 3)
	# 3. les points des lieux, puis leurs noms
	for v in visibles:
		var t: String = v[1]; var p: Vector2 = v[2]
		match t:
			"capitale":
				vue.draw_circle(p, 8.0, Color(0.24, 0.12, 0.04)); vue.draw_circle(p, 6.5, Color(0.98, 0.84, 0.35)); vue.draw_circle(p, 2.5, Color(0.47, 0.12, 0.08))
			"ville":
				vue.draw_circle(p, 6.0, Color(0.12, 0.12, 0.12)); vue.draw_circle(p, 4.5, Color.WHITE)
			"port":
				vue.draw_circle(p, 6.0, Color(0.12, 0.12, 0.12)); vue.draw_circle(p, 4.5, Color(0.75, 0.86, 1.0))
			"village":
				vue.draw_circle(p, 4.0, Color(1, 1, 1, 0.9)); vue.draw_circle(p, 3.0, Color(0.16, 0.16, 0.16))
			"guilde":
				vue.draw_rect(Rect2(p - Vector2(5, 5), Vector2(10, 10)), Color(1, 1, 1, 0.9)); vue.draw_rect(Rect2(p - Vector2(4, 4), Vector2(8, 8)), Color(0.47, 0.27, 0.67))
			_:
				var pts := PackedVector2Array([p + Vector2(0, -6), p + Vector2(6, 0), p + Vector2(0, 6), p + Vector2(-6, 0)])
				vue.draw_colored_polygon(pts, Color(0.8, 0.16, 0.16)); vue.draw_polyline(pts + PackedVector2Array([pts[0]]), Color(1, 1, 1, 0.9), 1.2, true)
	for nl in noms_lieux:
		var t: String = nl[0]
		var col := Color(0.35, 0.08, 0.04) if t == "capitale" else (Color(0.08, 0.08, 0.08) if t in ["ville", "port", "village"] else (Color(0.24, 0.08, 0.36) if t == "guilde" else Color(0.43, 0.08, 0.08)))
		_texte(Vector2(nl[1].x, nl[1].y + nl[5]), nl[2], nl[3], nl[4], col, Color(1.0, 0.98, 0.94, 0.85), 4)
	# les lieux secrets déjà trouvés : une étoile dorée
	for ls: Dictionary in secrets:
		var p := uv_vers_vue(monde_vers_uv(float(ls.x), float(ls.z)))
		if not vr.has_point(p): continue
		var et := PackedVector2Array()
		for k in 10: et.append(p + Vector2(0, -8.0 if k % 2 == 0 else -3.4).rotated(TAU * k / 10.0))
		vue.draw_colored_polygon(et, Color(1.0, 0.82, 0.25)); vue.draw_polyline(et + PackedVector2Array([et[0]]), Color(0.25, 0.12, 0.02), 1.4, true)
		if zoom >= 1.8: _texte(p + Vector2(0, 21), String(ls.nom), _f_gras, int(13 * gros), Color(0.5, 0.28, 0.0), Color(1, 0.98, 0.9, 0.9), 4)
	# quêtes : ! (à prendre) et ◆ (suivie)
	for i in marques.size():
		var m: Array = marques[i]
		var gros_m := String(m[2]) == "◆" and i == 0
		if not gros_m and zoom < 1.8: continue          # les « ! » des quêtes à prendre, quand on zoome un peu
		var p := uv_vers_vue(monde_vers_uv((m[0] as Vector3).x, (m[0] as Vector3).z))
		_texte(p + Vector2(0, 8), String(m[2]), _f_gras, 30 if gros_m else 22, m[1], Color(0.1, 0.05, 0.0), 6)
	# le joueur : une flèche dans le sens de la marche
	var pj := uv_vers_vue(monde_vers_uv(joueur.x, joueur.z))
	var dvt := Vector2(sin(cap), cos(cap)).normalized()
	var cote_v := Vector2(-dvt.y, dvt.x)
	var tri := PackedVector2Array([pj + dvt * 13.0, pj - dvt * 7.0 + cote_v * 8.0, pj - dvt * 3.0, pj - dvt * 7.0 - cote_v * 8.0])
	vue.draw_circle(pj, 15.0, Color(1.0, 0.25, 0.2, 0.18))
	vue.draw_colored_polygon(tri, Color(0.95, 0.18, 0.14))
	vue.draw_polyline(tri + PackedVector2Array([tri[0]]), Color.WHITE, 2.0, true)
	# échelle et nord
	var m_par_px := WD.WORLD / s
	var dist := 100.0
	for c in [100.0, 200.0, 500.0, 1000.0, 2000.0, 5000.0, 10000.0]:
		dist = c
		if c / m_par_px >= 90.0: break
	var lpx := dist / m_par_px
	var b0 := Vector2(18, vue.size.y - 22)
	vue.draw_rect(Rect2(b0 - Vector2(8, 26), Vector2(lpx + 16, 36)), Color(1, 1, 1, 0.72))
	for k in 4:
		vue.draw_rect(Rect2(b0 + Vector2(lpx * k / 4.0, -3), Vector2(lpx / 4.0, 6)), Color(0.12, 0.12, 0.12) if k % 2 == 0 else Color(0.97, 0.97, 0.97))
	vue.draw_rect(Rect2(b0 + Vector2(0, -3), Vector2(lpx, 6)), Color(0.12, 0.12, 0.12), false, 1.0)
	_texte(b0 + Vector2(lpx * 0.5, -9), ("%d km" % int(dist / 1000.0)) if dist >= 1000.0 else ("%d m" % int(dist)), _f_gras, 14, Color(0.1, 0.1, 0.1), Color(0, 0, 0, 0), 0)
	var nn := Vector2(vue.size.x - 34, 46)
	vue.draw_colored_polygon(PackedVector2Array([nn + Vector2(0, -22), nn + Vector2(9, 8), nn + Vector2(0, 2), nn + Vector2(-9, 8)]), Color(0.12, 0.12, 0.12, 0.92))
	_texte(nn + Vector2(0, -28), "N", _f_gras, 18, Color.WHITE, Color(0.1, 0.1, 0.1, 0.9), 4)
