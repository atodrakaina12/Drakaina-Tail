class_name StyleUI
## Le style commun des menus de la Refonte (écran titre, réglages, pause) : verre sombre, filets d'or,
## polices Cinzel (titres) et Alegreya Sans (texte), petites icônes dessinées.

const OR := Color(0.95, 0.78, 0.35)
const OR_CLAIR := Color(1.0, 0.88, 0.55)
const TEXTE := Color(0.94, 0.93, 0.96)
const TEXTE_DOUX := Color(0.72, 0.72, 0.78)
static var _polices := {}

static func police(nom: String) -> Font:
	if not _polices.has(nom):
		var chemin: String = {"titre": "res://assets/fonts/CinzelDecorative-Black.ttf", "titre2": "res://assets/fonts/CinzelDecorative-Bold.ttf",
			"cinzel": "res://assets/fonts/Cinzel.ttf", "texte": "res://assets/fonts/AlegreyaSans-Medium.ttf", "gras": "res://assets/fonts/AlegreyaSans-Bold.ttf"}.get(nom, "")
		_polices[nom] = load(chemin) if chemin != "" and ResourceLoader.exists(chemin) else null
	return _polices[nom]

static func boite(fond: Color, bord := Color(0, 0, 0, 0), largeur := 0, rayon := 10, marge := 14) -> StyleBoxFlat:
	var s := StyleBoxFlat.new(); s.bg_color = fond
	s.border_color = bord; s.set_border_width_all(largeur)
	s.set_corner_radius_all(rayon)
	s.content_margin_left = marge; s.content_margin_right = marge; s.content_margin_top = marge * 0.7; s.content_margin_bottom = marge * 0.7
	s.anti_aliasing = true
	return s

## un panneau de verre sombre cerclé d'or
static func panneau() -> StyleBoxFlat:
	var s := boite(Color(0.035, 0.03, 0.055, 0.93), Color(OR, 0.75), 1, 14, 26)
	s.shadow_color = Color(0, 0, 0, 0.55); s.shadow_size = 18
	return s

static func etiquette(t: String, taille := 18, c := TEXTE, nom_police := "texte") -> Label:
	var l := Label.new(); l.text = t
	var f := police(nom_police)
	if f: l.add_theme_font_override("font", f)
	l.add_theme_font_size_override("font_size", taille)
	l.add_theme_color_override("font_color", c)
	return l

## un titre doré (Cinzel), avec un contour et une ombre
static func titre(t: String, taille := 30) -> Label:
	var l := etiquette(t, taille, OR, "titre2")
	l.add_theme_color_override("font_outline_color", Color(0.12, 0.05, 0.02)); l.add_theme_constant_override("outline_size", 6)
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.55)); l.add_theme_constant_override("shadow_offset_y", 3)
	return l

## un bouton des menus : verre sombre, filet d'or ; « principal » : bouton doré
static func bouton(t: String, principal := false, taille := 20) -> Button:
	var b := Button.new(); b.text = t
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	var f := police("gras")
	if f: b.add_theme_font_override("font", f)
	b.add_theme_font_size_override("font_size", taille)
	if principal:
		b.add_theme_stylebox_override("normal", boite(Color(0.93, 0.74, 0.3, 0.95), OR_CLAIR, 1, 10))
		b.add_theme_stylebox_override("hover", boite(Color(1.0, 0.84, 0.44, 1.0), Color.WHITE, 2, 10))
		b.add_theme_stylebox_override("pressed", boite(Color(0.82, 0.62, 0.22, 1.0), OR, 2, 10))
		b.add_theme_stylebox_override("focus", boite(Color(0, 0, 0, 0), Color.WHITE, 1, 10))
		b.add_theme_color_override("font_color", Color(0.1, 0.06, 0.03))
		b.add_theme_color_override("font_hover_color", Color(0.06, 0.04, 0.02))
		b.add_theme_color_override("font_pressed_color", Color(0.06, 0.04, 0.02))
		b.add_theme_color_override("font_focus_color", Color(0.06, 0.04, 0.02))
	else:
		b.add_theme_stylebox_override("normal", boite(Color(0.02, 0.02, 0.04, 0.62), Color(1, 1, 1, 0.16), 1, 10))
		b.add_theme_stylebox_override("hover", boite(Color(0.12, 0.09, 0.16, 0.86), OR, 2, 10))
		b.add_theme_stylebox_override("pressed", boite(Color(0.3, 0.22, 0.1, 0.9), OR, 2, 10))
		b.add_theme_stylebox_override("focus", boite(Color(0, 0, 0, 0), Color(OR, 0.8), 1, 10))
		b.add_theme_color_override("font_color", TEXTE)
		b.add_theme_color_override("font_hover_color", OR_CLAIR)
		b.add_theme_color_override("font_focus_color", TEXTE)
		b.add_theme_color_override("font_pressed_color", OR_CLAIR)
	b.mouse_entered.connect(func(): SonsMonde.ui("survol"))
	b.pressed.connect(func(): SonsMonde.ui("clic"))
	return b


## une petite icône dorée dessinée (continuer, nouveau, réglages, crédits, quitter, reprendre, titre)
class Icone extends Control:
	var forme := ""
	var couleur := StyleUI.OR
	func _init(f: String, c := StyleUI.OR) -> void:
		forme = f; couleur = c
		custom_minimum_size = Vector2(26, 26)
		mouse_filter = Control.MOUSE_FILTER_IGNORE
	func _draw() -> void:
		var c := size * 0.5; var r := minf(size.x, size.y) * 0.42
		match forme:
			"continuer", "reprendre":
				draw_colored_polygon(PackedVector2Array([c + Vector2(-r * 0.55, -r * 0.8), c + Vector2(r * 0.85, 0), c + Vector2(-r * 0.55, r * 0.8)]), couleur)
			"nouveau":
				for k in 8:
					var a := TAU * k / 8.0
					var l := r if k % 2 == 0 else r * 0.45
					draw_line(c, c + Vector2(cos(a), sin(a)) * l, couleur, 2.2, true)
				draw_circle(c, r * 0.22, couleur)
			"reglages":
				draw_arc(c, r * 0.62, 0, TAU, 24, couleur, 2.6, true)
				for k in 8:
					var a := TAU * k / 8.0
					draw_line(c + Vector2(cos(a), sin(a)) * r * 0.62, c + Vector2(cos(a), sin(a)) * r, couleur, 3.2, true)
				draw_circle(c, r * 0.24, couleur)
			"credits":
				var x0 := c.x - r * 0.8; var x1 := c.x + r * 0.8
				for k in 4:
					var y := c.y - r * 0.7 + k * r * 0.47
					draw_line(Vector2(x0, y), Vector2(x1 - (r * 0.5 if k == 3 else 0.0), y), couleur, 2.2, true)
			"quitter":
				draw_arc(c, r * 0.75, -PI * 0.32, PI * 1.32, 24, couleur, 2.6, true)
				draw_line(c + Vector2(0, -r), c + Vector2(0, -r * 0.1), couleur, 2.6, true)
			"titre":
				draw_colored_polygon(PackedVector2Array([c + Vector2(0, -r), c + Vector2(r, -r * 0.05), c + Vector2(-r, -r * 0.05)]), couleur)
				draw_rect(Rect2(c + Vector2(-r * 0.7, -r * 0.05), Vector2(r * 1.4, r * 0.95)), couleur, false, 2.2)
			"son":
				draw_colored_polygon(PackedVector2Array([c + Vector2(-r, -r * 0.35), c + Vector2(-r * 0.45, -r * 0.35), c + Vector2(r * 0.05, -r * 0.85), c + Vector2(r * 0.05, r * 0.85), c + Vector2(-r * 0.45, r * 0.35), c + Vector2(-r, r * 0.35)]), couleur)
				draw_arc(c + Vector2(r * 0.1, 0), r * 0.55, -0.9, 0.9, 10, couleur, 2.0, true)
				draw_arc(c + Vector2(r * 0.1, 0), r * 0.9, -0.9, 0.9, 12, couleur, 2.0, true)
			"ecran":
				draw_rect(Rect2(c + Vector2(-r, -r * 0.75), Vector2(r * 2.0, r * 1.25)), couleur, false, 2.4)
				draw_line(c + Vector2(0, r * 0.5), c + Vector2(0, r * 0.9), couleur, 2.4, true); draw_line(c + Vector2(-r * 0.5, r * 0.9), c + Vector2(r * 0.5, r * 0.9), couleur, 2.4, true)
			"compte":
				draw_circle(c + Vector2(0, -r * 0.38), r * 0.36, couleur)
				draw_arc(c + Vector2(0, r * 0.62), r * 0.72, PI, TAU, 18, couleur, 2.6, true)
			_:
				draw_circle(c, r * 0.4, couleur)

## un bouton de menu avec son icône à gauche
static func bouton_icone(t: String, icone: String, principal := false, taille := 20) -> Button:
	var b := bouton(t, principal, taille)
	# la place de l'icône : une marge à gauche dans tous les états du bouton
	for etat in ["normal", "hover", "pressed", "focus", "disabled"]:
		var sb := b.get_theme_stylebox(etat) as StyleBoxFlat
		if sb:
			sb = sb.duplicate() as StyleBoxFlat
			sb.content_margin_left = 58.0
			b.add_theme_stylebox_override(etat, sb)
	var ic := Icone.new(icone, Color(0.12, 0.07, 0.03) if principal else OR)
	ic.position = Vector2(18, 0)
	b.add_child(ic)
	b.resized.connect(func(): ic.position = Vector2(18, (b.size.y - 26.0) * 0.5))
	return b
