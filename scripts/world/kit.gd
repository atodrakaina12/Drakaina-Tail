class_name Kit
## Petits outils de géométrie : chaque « lot » regroupe un SurfaceTool par matériau.
## Les UV sont en mètres divisés par l'échelle de la texture, pour un rendu net partout.

var st := {}          # nom de matériau -> SurfaceTool
var tex_scale := {}   # nom -> mètres par répétition de texture

func _init(scales := {}):
	tex_scale = scales

func s(mat: String) -> SurfaceTool:
	if not st.has(mat):
		var t := SurfaceTool.new()
		t.begin(Mesh.PRIMITIVE_TRIANGLES)
		st[mat] = t
	return st[mat]

func sc(mat: String) -> float:
	return tex_scale.get(mat, 2.0)

## quadrilatère a,b,c,d (sens anti-horaire vu de devant), uv en mètres
func quad(mat: String, a: Vector3, b: Vector3, c: Vector3, d: Vector3, col := Color.WHITE, uv0 := Vector2.ZERO, uvs := Vector2.ZERO):
	var t := s(mat)
	var n := (b - a).cross(c - a).normalized()
	if n == Vector3.ZERO: n = (c - a).cross(d - a).normalized()
	var k := 1.0 / sc(mat)
	var u := (b - a)
	var w := u.length(); var h := (d - a).length()
	if uvs == Vector2.ZERO: uvs = Vector2(w, h)
	var ua := uv0 * k; var ub := (uv0 + Vector2(uvs.x, 0)) * k; var uc := (uv0 + uvs) * k; var ud := (uv0 + Vector2(0, uvs.y)) * k
	# v vers le bas dans l'image : on inverse pour que le haut du mur soit en haut de texture
	ua.y = -ua.y; ub.y = -ub.y; uc.y = -uc.y; ud.y = -ud.y
	var tg := Plane(u.normalized(), 1.0)
	for p in [[a, ua], [c, uc], [b, ub], [a, ua], [d, ud], [c, uc]]:
		t.set_color(col); t.set_normal(n); t.set_uv(p[1]); t.set_tangent(tg)
		t.add_vertex(p[0])

func tri(mat: String, a: Vector3, b: Vector3, c: Vector3, col := Color.WHITE, ua := Vector2.ZERO, ub := Vector2.ZERO, uc := Vector2.ZERO):
	var t := s(mat)
	var n := (b - a).cross(c - a).normalized()
	var k := 1.0 / sc(mat)
	var tg := Plane((b - a).normalized(), 1.0)
	for p in [[a, ua], [c, uc], [b, ub]]:
		t.set_color(col); t.set_normal(n); t.set_uv(Vector2(p[1].x, -p[1].y) * k); t.set_tangent(tg)
		t.add_vertex(p[0])

## boîte orientée : centre, demi-tailles, base (axes), couleur
func box(mat: String, c: Vector3, he: Vector3, basis := Basis.IDENTITY, col := Color.WHITE, faces := 63, uvo := Vector2.ZERO):
	var X := basis.x * he.x; var Y := basis.y * he.y; var Z := basis.z * he.z
	var p := func(i, j, k): return c + X * i + Y * j + Z * k
	var W := he.x * 2; var H := he.y * 2; var D := he.z * 2
	if faces & 1:  # +Z
		quad(mat, p.call(-1, -1, 1), p.call(1, -1, 1), p.call(1, 1, 1), p.call(-1, 1, 1), col, uvo, Vector2(W, H))
	if faces & 2:  # -Z
		quad(mat, p.call(1, -1, -1), p.call(-1, -1, -1), p.call(-1, 1, -1), p.call(1, 1, -1), col, uvo, Vector2(W, H))
	if faces & 4:  # +X
		quad(mat, p.call(1, -1, 1), p.call(1, -1, -1), p.call(1, 1, -1), p.call(1, 1, 1), col, uvo, Vector2(D, H))
	if faces & 8:  # -X
		quad(mat, p.call(-1, -1, -1), p.call(-1, -1, 1), p.call(-1, 1, 1), p.call(-1, 1, -1), col, uvo, Vector2(D, H))
	if faces & 16:  # +Y
		quad(mat, p.call(-1, 1, 1), p.call(1, 1, 1), p.call(1, 1, -1), p.call(-1, 1, -1), col, uvo, Vector2(W, D))
	if faces & 32:  # -Y
		quad(mat, p.call(-1, -1, -1), p.call(1, -1, -1), p.call(1, -1, 1), p.call(-1, -1, 1), col, uvo, Vector2(W, D))

## cylindre (ou cône si r2 != r1) vertical ou le long de `axis`
func cyl(mat: String, a: Vector3, b: Vector3, r1: float, r2: float, seg := 8, col := Color.WHITE, cap := true, under := false):
	var t := s(mat)
	var ax := (b - a)
	var L := ax.length()
	var up := ax / maxf(L, 0.0001)
	var side := up.cross(Vector3.UP if absf(up.y) < 0.95 else Vector3.RIGHT).normalized()
	var fw := side.cross(up).normalized()
	var k := 1.0 / sc(mat)
	var circ := TAU * maxf(r1, r2)
	for i in seg:
		var a0 := TAU * i / seg; var a1 := TAU * (i + 1) / seg
		var d0 := side * cos(a0) + fw * sin(a0); var d1 := side * cos(a1) + fw * sin(a1)
		var p00 := a + d0 * r1; var p01 := a + d1 * r1; var p10 := b + d0 * r2; var p11 := b + d1 * r2
		var u0 := circ * i / seg * k; var u1 := circ * (i + 1) / seg * k
		var tg := Plane((d1 - d0).normalized(), 1.0)
		# faces tournées vers l'extérieur (Godot : sens horaire vu de devant)
		for q in [[p00, d0, Vector2(u0, 0)], [p01, d1, Vector2(u1, 0)], [p11, d1, Vector2(u1, -L * k)], [p00, d0, Vector2(u0, 0)], [p11, d1, Vector2(u1, -L * k)], [p10, d0, Vector2(u0, -L * k)]]:
			t.set_color(col); t.set_normal(q[1]); t.set_uv(q[2]); t.set_tangent(tg); t.add_vertex(q[0])
		if cap and r2 > 0.001:
			tri(mat, b, p11, p10, col)
		if under and r1 > 0.001:
			tri(mat, a, p00, p01, col.darkened(0.35))

func commit_to(parent: Node3D, mats: Dictionary, name := "lot", shadows := true) -> MeshInstance3D:
	var mesh := ArrayMesh.new()
	for m in st:
		var t: SurfaceTool = st[m]
		t.index()
		t.commit(mesh)
		mesh.surface_set_material(mesh.get_surface_count() - 1, mats.get(m))
	var mi := MeshInstance3D.new()
	mi.name = name
	mi.mesh = mesh
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadows else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	st.clear()
	return mi

## maillage seul (surfaces nommées d'après leur matériau), sans créer de nœud
func commit_mesh(mats := {}) -> ArrayMesh:
	var mesh := ArrayMesh.new()
	for m in st:
		var t: SurfaceTool = st[m]
		t.index()
		t.commit(mesh)
		var si := mesh.get_surface_count() - 1
		mesh.surface_set_name(si, m)
		if mats.has(m): mesh.surface_set_material(si, mats[m])
	st.clear()
	return mesh
