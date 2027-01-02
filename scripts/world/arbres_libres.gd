class_name ArbresLibres extends Node3D
## Les arbres posés un par un (parcs et places des villes, l'arbre géant, la tombe de Tenro), hors de la carte des
## forêts. Rangés par carreaux de 96 m ; comme en forêt : maillage fin tout près, maillage simple ensuite, panneau au
## loin, plus rien au-delà. (Jusqu'à la 3.3.1, les 5 800 arbres de toutes les villes du royaume étaient dessinés en
## détail maximal à chaque image, où que soit le joueur : 56 millions de triangles, autant pour chaque étage d'ombre.)

const T := 96.0
const FONDU := 8.0
var foret: Foret
var carreaux := {}               # clé -> {"arbres", "c": centre, "k": agrandissement des distances, "n": [nœuds fins, simples, panneaux]}
var mat_imp: ShaderMaterial
var q_pose := -1

func setup(f: Foret) -> void:
	foret = f
	mat_imp = f.mat_imp_pres.duplicate()
	mat_imp.set_shader_parameter("libre", true)

## [variante, x, y, z, échelle, orientation]
func ajouter(v: int, x: float, y: float, z: float, e: float, yaw: float) -> void:
	var k := maxf(1.0, e / 0.85)           # un arbre géant se voit de plus loin
	var cle := Vector3i(floori(x / T), floori(z / T), roundi(k * 10.0))
	if not carreaux.has(cle): carreaux[cle] = {"arbres": [], "c": Vector2((cle.x + 0.5) * T, (cle.y + 0.5) * T), "k": k, "n": [[], [], []], "vu": [false, false, false]}
	carreaux[cle].arbres.append([v, x, y, z, e, yaw])

func _bandes(q: int, k: float) -> Array:
	var d: Array = Foret.QUAL[q]
	var a := float(d[0]) * k; var b := float(d[1]) * k; var c := float(d[2]) * minf(k, 1.5)
	return [Vector4(-1.0, 0.0, a - FONDU * 0.5, a + FONDU * 0.5), Vector4(a - FONDU * 0.5, a + FONDU * 0.5, b - FONDU * 0.5, b + FONDU * 0.5),
		Vector4(b - FONDU * 0.5, b + FONDU * 0.5, c * 0.86, c)]

func maj(c2: Vector2, q: int) -> void:
	if q != q_pose:
		q_pose = q
		for cle in carreaux:
			for i in 3:
				for n in carreaux[cle].n[i]: (n as Node).queue_free()
				carreaux[cle].n[i] = []; carreaux[cle].vu[i] = false
	var loin := float(Foret.QUAL[q][2]) * 1.5 + T
	for cle in carreaux:
		var t: Dictionary = carreaux[cle]
		var d: float = (t.c as Vector2).distance_to(c2)
		if d > loin and not (t.vu[2] or t.vu[1] or t.vu[0]): continue
		var b := _bandes(q, t.k)
		for i in 3:
			# la plus petite et la plus grande distance possibles d'un arbre du carreau (la caméra peut bouger de 4 m entre deux mises à jour)
			var voulu: bool = d - T * 0.71 - 7.0 < (b[i] as Vector4).w and d + T * 0.71 + 7.0 > (b[i] as Vector4).x
			if voulu and (t.n[i] as Array).is_empty(): _batir(t, i, b[i])
			if voulu != bool(t.vu[i]):
				t.vu[i] = voulu
				if voulu or i == 2:
					for n in t.n[i]: (n as Node3D).visible = voulu
				else:
					for n in t.n[i]: (n as Node).queue_free()
					t.n[i] = []
		if t.vu[2]:
			for n in t.n[2]: (n as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if d < 300.0 else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _batir(t: Dictionary, niveau: int, bande: Vector4) -> void:
	var o := Vector3((t.c as Vector2).x, 0.0, (t.c as Vector2).y)
	var groupes := {}
	for a in t.arbres:
		var g: int = int(a[0]) if niveau < 2 else 0
		if not groupes.has(g): groupes[g] = []
		groupes[g].append(a)
	for g in groupes:
		var l: Array = groupes[g]
		var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_custom_data = niveau == 2
		mm.mesh = foret.meshes[g][niveau] if niveau < 2 else foret.mm_pres.mesh
		mm.instance_count = l.size()
		var boite := AABB()
		for i in l.size():
			var a: Array = l[i]
			var p := Vector3(a[1], a[2], a[3]) - o
			if niveau < 2: mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, a[5]).scaled(Vector3.ONE * float(a[4])), p))
			else:
				mm.set_instance_transform(i, Transform3D(Basis.IDENTITY, p))
				mm.set_instance_custom_data(i, Color(float(a[0]), float(a[4]), float(a[5]), float(int(Foret.meta.variantes[int(a[0])].espece))))
			var r := 32.0 * float(a[4])
			var b := AABB(p - Vector3(r, r, r), Vector3(r, r, r) * 2.0)
			boite = b if i == 0 else boite.merge(b)
		var mi := MultiMeshInstance3D.new(); mi.multimesh = mm; mi.position = o
		if niveau == 2: mi.material_override = mat_imp
		mi.custom_aabb = boite
		mi.set_instance_shader_parameter("bande", bande)
		add_child(mi); (t.n[niveau] as Array).append(mi)
