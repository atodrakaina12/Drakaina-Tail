class_name HudCombat extends Control
## L'interface du combat (étape 14) : en bas, la barre des sorts (1 à 4) et des objets (5 potion, 6 éther) avec leur
## recharge, les jauges de PV, PM et d'expérience, le niveau et les joyaux ; en haut, la cible (ou le gardien d'un donjon) ;
## au centre, les messages, le passage de niveau et la perte de connaissance. Tout est dessiné ici (pas d'images).

var combat: Combat
var _pv := 1.0
var _pm := 1.0
var _xp := 0.0
var _info := ""
var _t_info := 0.0
var _banniere := ""
var _sous := ""
var _t_banniere := 0.0
var _taille_banniere := 54
var _cible_vue: Monstre = null
var _t_cible := 0.0
var _pv_cible := 1.0
var _vignette: TextureRect
var _ko: ColorRect
var _ko_texte: Label
var _t_ko := 0.0
const CASE := 58.0
const ECART := 8.0

func construire(c: Combat) -> void:
	combat = c
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_vignette = TextureRect.new()
	var g := Gradient.new(); g.set_color(0, Color(0.7, 0.0, 0.0, 0.0)); g.set_color(1, Color(0.75, 0.02, 0.0, 0.85))
	g.add_point(0.55, Color(0.7, 0.0, 0.0, 0.0))
	var gt := GradientTexture2D.new(); gt.gradient = g; gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.5, 0.5); gt.fill_to = Vector2(1.05, 0.5); gt.width = 256; gt.height = 256
	_vignette.texture = gt; _vignette.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_vignette.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; _vignette.stretch_mode = TextureRect.STRETCH_SCALE
	_vignette.mouse_filter = Control.MOUSE_FILTER_IGNORE; _vignette.modulate.a = 0.0
	add_child(_vignette)
	_ko = ColorRect.new(); _ko.color = Color(0.12, 0.0, 0.02, 0.0); _ko.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_ko.mouse_filter = Control.MOUSE_FILTER_IGNORE; _ko.visible = false
	add_child(_ko)
	_ko_texte = StyleUI.titre("Tu as perdu connaissance…", 40)
	_ko_texte.set_anchors_preset(Control.PRESET_CENTER); _ko_texte.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_ko_texte.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_ko.add_child(_ko_texte)

func maj_tout() -> void:
	if combat:
		_pv = combat.heros.pv / combat.heros.pv_max(); _pm = combat.heros.pm / combat.heros.pm_max()
	queue_redraw()

func maj(dt: float) -> void:
	var h := combat.heros
	_pv = lerpf(_pv, h.pv / h.pv_max(), 1.0 - exp(-dt * 8.0))
	_pm = lerpf(_pm, h.pm / h.pm_max(), 1.0 - exp(-dt * 8.0))
	_xp = lerpf(_xp, float(h.xp) / float(Heros.xp_requise(h.niveau)), 1.0 - exp(-dt * 5.0))
	_t_info -= dt; _t_banniere -= dt; _t_cible -= dt
	_vignette.modulate.a = maxf(0.0, _vignette.modulate.a - dt * 1.6)
	if _ko.visible:
		_t_ko += dt
		_ko.color.a = minf(0.62, _t_ko * 0.5)
		_ko_texte.modulate.a = clampf((_t_ko - 0.5) * 1.5, 0.0, 1.0)
	queue_redraw()

func montrer_cible(m: Monstre) -> void:
	_cible_vue = m; _t_cible = 4.0

func info(t: String) -> void:
	_info = t; _t_info = 2.6

func banniere(titre: String, sous: String) -> void:
	_banniere = titre; _sous = sous; _t_banniere = 5.0; _taille_banniere = 38

func niveau(n: int, nouveau: String) -> void:
	_taille_banniere = 54
	_banniere = "Niveau %d !" % n
	_sous = ("Nouveau sort : " + nouveau) if nouveau != "" else "Tes PV et tes PM sont au plus haut."
	_t_banniere = 4.5

func flash_degats() -> void:
	_vignette.modulate.a = 0.75

func ko(on: bool) -> void:
	_ko.visible = on; _t_ko = 0.0
	_ko.color.a = 0.0; _ko_texte.modulate.a = 0.0

# ---------------------------------------------------------------- dessin
func _texte(pos: Vector2, t: String, taille: int, c: Color, aligne := HORIZONTAL_ALIGNMENT_LEFT, largeur := -1.0, police := "gras", contour := 4) -> void:
	var f := StyleUI.police(police)
	if f == null: f = get_theme_default_font()
	if contour > 0: draw_string_outline(f, pos, t, aligne, largeur, taille, contour, Color(0.02, 0.01, 0.03, 0.85 * c.a))
	draw_string(f, pos, t, aligne, largeur, taille, c)

func _jauge(r: Rect2, k: float, c: Color, fond := Color(0.05, 0.04, 0.07, 0.85)) -> void:
	draw_style_box(StyleUI.boite(fond, Color(StyleUI.OR, 0.55), 1, int(r.size.y * 0.5), 0), r)
	if k > 0.003:
		var rr := Rect2(r.position + Vector2(2, 2), Vector2(maxf((r.size.x - 4.0) * clampf(k, 0.0, 1.0), r.size.y - 4.0), r.size.y - 4.0))
		var sb := StyleUI.boite(c, Color(0, 0, 0, 0), 0, int(rr.size.y * 0.5), 0)
		draw_style_box(sb, rr)
		draw_rect(Rect2(rr.position + Vector2(rr.size.y * 0.3, 1), Vector2(maxf(0.0, rr.size.x - rr.size.y * 0.6), rr.size.y * 0.32)), Color(1, 1, 1, 0.16))

func _draw() -> void:
	if combat == null or not combat.actif: return
	var S := size
	var h := combat.heros
	var n_cases := 6
	var larg := n_cases * CASE + (n_cases - 1) * ECART
	var x0 := (S.x - larg) * 0.5
	var y0 := S.y - CASE - 52.0
	# jauges
	var yj := y0 - 44.0
	var demi := (larg - 10.0) * 0.5
	_jauge(Rect2(x0, yj, demi, 18), _pv, Color(0.86, 0.2, 0.2))
	_jauge(Rect2(x0 + demi + 10.0, yj, demi, 18), _pm, Color(0.25, 0.48, 0.95))
	_texte(Vector2(x0, yj + 14), "PV %d / %d" % [ceili(h.pv), roundi(h.pv_max())], 15, Color(1, 0.96, 0.94), HORIZONTAL_ALIGNMENT_CENTER, demi, "gras", 3)
	_texte(Vector2(x0 + demi + 10.0, yj + 14), "PM %d / %d" % [floori(h.pm), roundi(h.pm_max())], 15, Color(0.94, 0.96, 1), HORIZONTAL_ALIGNMENT_CENTER, demi, "gras", 3)
	_jauge(Rect2(x0, yj + 23, larg, 8), _xp, Color(0.95, 0.75, 0.3))
	# niveau et joyaux
	var cn := Vector2(x0 - 36.0, yj + 14.0)
	draw_circle(cn, 25.0, Color(0.04, 0.03, 0.06, 0.92))
	draw_arc(cn, 25.0, 0, TAU, 40, Color(StyleUI.OR, 0.85), 2.0, true)
	draw_arc(cn, 21.0, -PI * 0.5, -PI * 0.5 + TAU * clampf(_xp, 0.0, 1.0), 40, Color(0.95, 0.75, 0.3, 0.9), 3.0, true)
	_texte(cn + Vector2(-25, 8), "%d" % h.niveau, 22, StyleUI.OR_CLAIR, HORIZONTAL_ALIGNMENT_CENTER, 50.0, "cinzel", 3)
	_texte(cn + Vector2(-25, -27), "Niv.", 13, Color(StyleUI.TEXTE_DOUX, 0.9), HORIZONTAL_ALIGNMENT_CENTER, 50.0)
	_joyau(Vector2(x0 + larg + 22.0, yj + 9.0))
	_texte(Vector2(x0 + larg + 34.0, yj + 15.0), "%d" % h.joyaux, 18, Color(0.7, 1.0, 0.92))
	_texte(Vector2(x0 + larg + 12.0, yj + 34.0), "%d / %d XP" % [h.xp, Heros.xp_requise(h.niveau)], 13, Color(StyleUI.TEXTE_DOUX, 0.95))
	# cases : 4 sorts, potion, éther
	var c_el: Color = Sorts.COULEUR[h.element]
	for i in n_cases:
		var r := Rect2(x0 + i * (CASE + ECART), y0, CASE, CASE)
		var actif := true
		var recharge := 0.0; var total := 1.0
		var bas := ""
		var bas_c := Color(0.85, 0.9, 1.0)
		if i < 4:
			var s := Sorts.sort(h.element, i)
			actif = h.niveau >= int(s.niv)
			recharge = float(combat.recharges[i]); total = float(s.rech) * h.recharge_k()
			bas = "%d" % int(s.pm)
			if h.pm < float(s.pm): bas_c = Color(1.0, 0.4, 0.35)
		else:
			var nom := "potion" if i == 4 else "ether"
			bas = "×%d" % int(h.objets.get(nom, 0))
			if int(h.objets.get(nom, 0)) <= 0: actif = false
			recharge = maxf(0.0, combat.t_objet); total = 1.4
		var bord := Color(c_el, 0.9) if i < 4 else (Color(0.9, 0.35, 0.35, 0.9) if i == 4 else Color(0.4, 0.6, 1.0, 0.9))
		draw_style_box(StyleUI.boite(Color(0.035, 0.03, 0.055, 0.9), bord if actif else Color(0.4, 0.4, 0.45, 0.6), 2, 10, 0), r)
		_icone(i, r.get_center(), c_el, actif)
		if recharge > 0.0 and actif:
			var k := clampf(recharge / maxf(total, 0.01), 0.0, 1.0)
			draw_style_box(StyleUI.boite(Color(0, 0, 0, 0.62), Color(0, 0, 0, 0), 0, 10, 0), Rect2(r.position, Vector2(r.size.x, r.size.y * k)))
			_texte(Vector2(r.position.x, r.get_center().y + 8), "%.1f" % recharge if recharge < 10.0 else "%d" % ceili(recharge), 19, Color(1, 1, 1), HORIZONTAL_ALIGNMENT_CENTER, CASE)
		if not actif and i < 4:
			draw_style_box(StyleUI.boite(Color(0, 0, 0, 0.55), Color(0, 0, 0, 0), 0, 10, 0), r)
			_texte(Vector2(r.position.x, r.get_center().y + 6), "niv. %d" % int(Sorts.NIVEAUX[i]), 14, Color(0.85, 0.85, 0.9), HORIZONTAL_ALIGNMENT_CENTER, CASE)
		_texte(r.position + Vector2(5, 15), "%d" % (i + 1), 14, Color(StyleUI.OR_CLAIR, 0.95))
		_texte(r.position + Vector2(0, CASE - 5), bas, 13, bas_c, HORIZONTAL_ALIGNMENT_RIGHT, CASE - 5)
	# message
	if _t_info > 0.0:
		_texte(Vector2(0, yj - 22), _info, 19, Color(1.0, 0.93, 0.75, clampf(_t_info * 2.0, 0.0, 1.0)), HORIZONTAL_ALIGNMENT_CENTER, S.x)
	# cible ou gardien
	var b: Monstre = combat.boss_actif
	if b and is_instance_valid(b) and b.vivant:
		var lb := 620.0
		var rb := Rect2((S.x - lb) * 0.5, 58, lb, 20)
		_texte(Vector2(0, 48), b.nom(), 24, StyleUI.OR_CLAIR, HORIZONTAL_ALIGNMENT_CENTER, S.x, "cinzel", 5)
		_jauge(rb, b.pv / b.pv_max, Color(0.78, 0.12, 0.1))
		_texte(Vector2(rb.position.x, rb.position.y + 16), "%d / %d" % [ceili(b.pv), roundi(b.pv_max)], 14, Color(1, 0.95, 0.9), HORIZONTAL_ALIGNMENT_CENTER, lb, "gras", 3)
	else:
		var m: Monstre = combat.cible
		if m == null and _t_cible > 0.0 and is_instance_valid(_cible_vue) and _cible_vue.vivant: m = _cible_vue
		if m and is_instance_valid(m):
			var lc := 340.0
			var rc := Rect2((S.x - lc) * 0.5, 64, lc, 14)
			var t := "%s  ·  niv. %d" % [m.nom(), m.niveau]
			if m.faible(h.element): t += "  ·  craint ta magie"
			_texte(Vector2(0, 56), t, 18, Color(1, 0.95, 0.88), HORIZONTAL_ALIGNMENT_CENTER, S.x)
			_jauge(rc, m.pv / m.pv_max, Color(0.82, 0.22, 0.18))
	_quete(S)
	# passage de niveau
	if _t_banniere > 0.0:
		var a := clampf(_t_banniere, 0.0, 1.0) * clampf((4.5 - _t_banniere) * 3.0, 0.0, 1.0)
		_texte(Vector2(0, S.y * 0.3), _banniere, _taille_banniere, Color(StyleUI.OR, a), HORIZONTAL_ALIGNMENT_CENTER, S.x, "titre2", 8)
		_texte(Vector2(0, S.y * 0.3 + 40), _sous, 22, Color(1, 0.96, 0.88, a), HORIZONTAL_ALIGNMENT_CENTER, S.x, "gras", 5)

## la quête suivie, en haut à droite : son titre, l'objectif, la distance et une flèche vers l'endroit où aller
func _quete(S: Vector2) -> void:
	var q = combat.jeu.get("quetes")
	if q == null: return
	var qs: Quetes = q
	var titre := ""; var obj := ""; var tete := ""
	if qs.suivie != "" and qs.etat.has(qs.suivie):
		var d: Dictionary = qs.Q[qs.suivie]
		tete = ("QUÊTE PRINCIPALE · CHAPITRE %d" % int(d.ch)) if int(d.get("main", 0)) == 1 else "QUÊTE SECONDAIRE"
		titre = String(d.t); obj = qs.objectif(qs.suivie)
	else:
		var p := qs.prochaine_principale()
		if p == "": return
		tete = "À FAIRE · CHAPITRE %d" % int(qs.Q[p].ch)
		titre = String(qs.Q[p].t)
		obj = "À voir : %s, au « ! » doré." % String(qs.pnj.get(String(qs.Q[p].g), {"n": "?"}).n)
	var w := 360.0
	var x := S.x - w - 22.0; var y := 108.0
	var f := StyleUI.police("texte")
	var lignes := 1 + int(f.get_string_size(obj, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x / (w - 28.0)) if f else 2
	var h := 74.0 + lignes * 19.0
	draw_style_box(StyleUI.boite(Color(0.035, 0.03, 0.055, 0.72), Color(StyleUI.OR, 0.45), 1, 10, 0), Rect2(x, y, w, h))
	_texte(Vector2(x + 14, y + 20), tete, 12, Color(StyleUI.OR, 0.9), HORIZONTAL_ALIGNMENT_LEFT, -1, "gras", 2)
	_texte(Vector2(x + 14, y + 43), titre, 19, StyleUI.OR_CLAIR, HORIZONTAL_ALIGNMENT_LEFT, w - 28, "gras", 3)
	if f:
		draw_multiline_string_outline(f, Vector2(x + 14, y + 66), obj, HORIZONTAL_ALIGNMENT_LEFT, w - 28, 15, -1, 3, Color(0, 0, 0, 0.7))
		draw_multiline_string(f, Vector2(x + 14, y + 66), obj, HORIZONTAL_ALIGNMENT_LEFT, w - 28, 15, -1, Color(0.94, 0.93, 0.9))
	var c := qs.cible_suivie()
	if c == Vector3.INF: return
	var jp: Vector3 = combat.jeu.player.global_position
	var v := c - jp
	var dist := Vector2(v.x, v.z).length()
	var yaw: float = combat.jeu.rig.yaw
	var rel := wrapf(atan2(v.x, v.z) - atan2(-sin(yaw), -cos(yaw)), -PI, PI)
	var centre := Vector2(x + w - 30.0, y + 30.0)
	var rot := -rel
	var pts := PackedVector2Array([Vector2(0, -13), Vector2(9, 9), Vector2(0, 4), Vector2(-9, 9)])
	for i in pts.size(): pts[i] = centre + pts[i].rotated(rot)
	draw_colored_polygon(pts, Color(1.0, 0.82, 0.3, 0.95))
	var dt := "%d m" % roundi(dist) if dist < 1000.0 else "%.1f km" % (dist / 1000.0)
	_texte(Vector2(x + w - 90.0, y + 58.0), dt, 13, Color(1, 0.95, 0.8), HORIZONTAL_ALIGNMENT_RIGHT, 80.0)

func _joyau(c: Vector2) -> void:
	var pts := PackedVector2Array([c + Vector2(0, -8), c + Vector2(7, -2), c + Vector2(0, 9), c + Vector2(-7, -2)])
	draw_colored_polygon(pts, Color(0.35, 0.95, 0.85))
	draw_polyline(PackedVector2Array([pts[0], pts[1], pts[2], pts[3], pts[0]]), Color(0.9, 1, 1, 0.9), 1.2, true)

## petites images dessinées : la forme du sort dans la couleur de sa magie, ou une fiole
func _icone(i: int, c: Vector2, col: Color, actif: bool) -> void:
	var k := 1.0 if actif else 0.45
	var cc := Color(col.r * k, col.g * k, col.b * k)
	match i:
		0:
			draw_circle(c + Vector2(6, -6), 9.0, Color(cc, 0.95))
			draw_circle(c + Vector2(6, -6), 4.5, Color(1, 1, 1, 0.8 * k))
			for j in 3: draw_line(c + Vector2(-2 - j * 5, 2 + j * 5), c + Vector2(-12 - j * 3, 12 + j * 1), Color(cc, 0.7 - j * 0.2), 3.0, true)
		1:
			draw_arc(c, 17.0, 0, TAU, 32, Color(cc, 0.9), 3.0, true)
			draw_arc(c, 10.0, 0.6, TAU - 0.6, 24, Color(cc, 0.7), 2.5, true)
			draw_circle(c, 3.5, Color(1, 1, 1, 0.7 * k))
		2:
			draw_line(c + Vector2(-16, 14), c + Vector2(16, -14), Color(cc, 0.95), 6.0, true)
			draw_line(c + Vector2(-16, 14), c + Vector2(16, -14), Color(1, 1, 1, 0.65 * k), 2.0, true)
			draw_colored_polygon(PackedVector2Array([c + Vector2(18, -16), c + Vector2(8, -13), c + Vector2(15, -6)]), Color(cc, 0.95))
		3:
			draw_rect(Rect2(c + Vector2(-5, -20), Vector2(10, 26)), Color(cc, 0.8))
			draw_arc(c + Vector2(0, 10), 14.0, 0, TAU, 28, Color(cc, 0.9), 3.0, true)
			draw_circle(c + Vector2(0, 10), 5.0, Color(1, 1, 1, 0.7 * k))
		4, 5:
			var liq := Color(0.9, 0.2, 0.25) if i == 4 else Color(0.25, 0.5, 1.0)
			liq = Color(liq.r * k, liq.g * k, liq.b * k)
			draw_circle(c + Vector2(0, 5), 12.0, Color(liq, 0.95))
			draw_rect(Rect2(c + Vector2(-4, -15), Vector2(8, 10)), Color(0.85 * k, 0.9 * k, 0.95 * k, 0.8))
			draw_rect(Rect2(c + Vector2(-5, -18), Vector2(10, 4)), Color(0.6 * k, 0.42 * k, 0.25 * k))
			draw_circle(c + Vector2(-4, 1), 3.0, Color(1, 1, 1, 0.5 * k))
