class_name Tenue extends Resource
## Une tenue qu'on peut passer à un personnage VRoid : les vêtements d'un autre modèle (haut, bas, robe, chaussures),
## avec leurs os (ceux des jupes et des pans, et leurs ressorts). On la « greffe » sur le squelette : chaque vêtement
## suit les os du même nom (le corps du personnage la porte à sa taille) ; ses propres vêtements sont cachés.

@export var nom := ""
@export var maillages: Array[ArrayMesh] = []
@export var liaisons: Array[PackedStringArray] = []    # par maillage : l'os de chaque liaison
@export var poses: Array = []                            # par maillage : Array[Transform3D], la pose de liaison d'origine
@export var os_noms := PackedStringArray()               # os à ajouter (jupes, pans…) dans l'ordre parents d'abord
@export var os_parents := PackedStringArray()
@export var os_repos: Array[Transform3D] = []            # repos local de ces os
@export var ressorts: Array[Resource] = []               # VRMSpringBone de ces os
@export var textures := {}                               # "maillage/surface/paramètre" -> image importée (kits extraits)

static func est_vetement(nom_mat: String) -> bool:
	var n := nom_mat.to_upper()
	return n.contains("_CLOTH") and not n.contains("_HAIR")

func charger_textures() -> void:
	for cle in textures:
		var parts := String(cle).split("/")
		if parts.size() != 3: continue
		var m := int(parts[0]); var i := int(parts[1])
		if m >= maillages.size() or i >= maillages[m].get_surface_count(): continue
		var mat := maillages[m].surface_get_material(i) as ShaderMaterial
		if mat and ResourceLoader.exists(String(textures[cle])): mat.set_shader_parameter(parts[2], load(String(textures[cle])))

## extrait les vêtements d'un modèle VRoid ; prefixe : pour renommer les os ajoutés (ceux des jupes) ;
## sans : pièces à laisser (morceaux de noms de matériaux)
static func extraire(modele: Node, nom_: String, prefixe := "t_", sans := PackedStringArray()) -> Tenue:
	var sk: Skeleton3D = modele.find_children("*", "Skeleton3D", true, false)[0]
	var t := Tenue.new(); t.nom = nom_
	var utiles := {}
	var brutes := []      # [ArrayMesh, noms, poses] avant renommage
	for mi in modele.find_children("*", "MeshInstance3D", true, false):
		var m: MeshInstance3D = mi
		if m.skin == null or m.mesh == null: continue
		var am := ArrayMesh.new()
		for i in m.mesh.get_surface_count():
			var mat := m.mesh.surface_get_material(i)
			if mat == null or not est_vetement(mat.resource_name): continue
			var exclu := false
			for s in sans:
				if mat.resource_name.to_upper().contains(String(s).to_upper()): exclu = true
			if exclu: continue
			var arr := m.mesh.surface_get_arrays(i)
			am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
			am.surface_set_material(am.get_surface_count() - 1, mat)
			am.surface_set_name(am.get_surface_count() - 1, String(mat.resource_name))
		if am.get_surface_count() == 0: continue
		# le maillage dans le repère du squelette (les poses de liaison s'y rapportent)
		var xf := sk.global_transform.affine_inverse() * m.global_transform if m.is_inside_tree() and sk.is_inside_tree() else Transform3D.IDENTITY
		var noms := PackedStringArray()
		var ps: Array = []
		for b in m.skin.get_bind_count():
			var bn := String(m.skin.get_bind_name(b))
			if bn == "" and m.skin.get_bind_bone(b) >= 0: bn = sk.get_bone_name(m.skin.get_bind_bone(b))
			noms.append(bn); ps.append(m.skin.get_bind_pose(b) * xf.affine_inverse() if not xf.is_equal_approx(Transform3D.IDENTITY) else m.skin.get_bind_pose(b))
			utiles[bn] = true
		brutes.append([am, noms, ps])
	# les os propres aux vêtements (pas ceux du corps humain) : les jupes, les pans, avec leurs parents
	var ajout := []
	for b in sk.get_bone_count():
		var n := sk.get_bone_name(b)
		if not n.begins_with("J_Sec") or n.contains("Hair"): continue
		if not utiles.has(n): continue
		var chaine := []
		var c := b
		while c >= 0 and sk.get_bone_name(c).begins_with("J_Sec") and not (c in ajout) and not (c in chaine):
			chaine.push_front(c); c = sk.get_bone_parent(c)
		for k in chaine: if not (k in ajout): ajout.append(k)
	# les enfants des os ajoutés (bouts de chaînes de ressorts)
	var i := 0
	while i < ajout.size():
		for e in sk.get_bone_children(ajout[i]):
			if sk.get_bone_name(e).begins_with("J_Sec") and not (e in ajout): ajout.append(e)
		i += 1
	var renomme := {}
	for b in ajout: renomme[sk.get_bone_name(b)] = prefixe + sk.get_bone_name(b)
	for b in ajout:
		t.os_noms.append(renomme[sk.get_bone_name(b)])
		var p := sk.get_bone_parent(b)
		var pn := sk.get_bone_name(p) if p >= 0 else ""
		t.os_parents.append(String(renomme.get(pn, pn)))
		t.os_repos.append(sk.get_bone_rest(b))
	for br in brutes:
		var noms2 := PackedStringArray()
		for n in (br[1] as PackedStringArray): noms2.append(String(renomme.get(n, n)))
		t.maillages.append(br[0]); t.liaisons.append(noms2); t.poses.append(br[2])
	var sec = modele.find_child("secondary", true, false)
	if sec:
		for sb in sec.spring_bones:
			if sb == null or sb.joint_nodes.is_empty() or not renomme.has(String(sb.joint_nodes[0])): continue
			var d = sb.duplicate()
			var j := PackedStringArray()
			for n in sb.joint_nodes: j.append(String(renomme.get(String(n), String(n))) if String(n) != "" else "")
			d.joint_nodes = j
			if String(d.center_bone) != "": d.center_bone = String(renomme.get(String(d.center_bone), String(d.center_bone)))
			t.ressorts.append(d)
	return t

## une version retaillée du haut : sous la hauteur « y0 » (pose de repos, debout les bras écartés), les pans sont
## coupés net (allonge = 0) ou allongés (allonge > 1). Le pantalon et les chaussures ne changent pas.
func taillee(y0: float, allonge: float) -> Tenue:
	var t := Tenue.new()
	t.nom = nom; t.liaisons = liaisons; t.poses = poses
	t.os_noms = os_noms; t.os_parents = os_parents; t.os_repos = os_repos; t.ressorts = ressorts
	for am in maillages:
		var nm := ArrayMesh.new()
		for i in am.get_surface_count():
			var mat := am.surface_get_material(i)
			var arr := am.surface_get_arrays(i)
			if am.surface_get_name(i).to_upper().contains("TOPS"):
				if allonge > 0.0:
					var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
					for k in v.size():
						if v[k].y < y0: v[k].y = y0 - (y0 - v[k].y) * allonge
					arr[Mesh.ARRAY_VERTEX] = v
				else: arr = _couper(arr, y0)
			if (arr[Mesh.ARRAY_INDEX] as PackedInt32Array).is_empty(): continue
			nm.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
			nm.surface_set_material(nm.get_surface_count() - 1, mat)
			nm.surface_set_name(nm.get_surface_count() - 1, am.surface_get_name(i))
		t.maillages.append(nm)
	return t

## coupe la surface au plan y = y0 : les triangles à cheval sont recoupés exactement
static func _couper(arr: Array, y0: float) -> Array:
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
	var orig := PackedInt32Array()          # le sommet d'origine de chaque nouveau sommet
	var pos := PackedVector3Array()
	var uv0: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV]
	var uv := PackedVector2Array()
	var out := PackedInt32Array()
	var connus := {}
	for k in range(0, idx.size(), 3):
		var tri := [idx[k], idx[k + 1], idx[k + 2]]
		var poly := []
		for e in 3:
			var a: int = tri[e]; var b: int = tri[(e + 1) % 3]
			if v[a].y >= y0: poly.append([a, a, 0.0])
			if (v[a].y >= y0) != (v[b].y >= y0):
				var h := a if v[a].y >= y0 else b
				var bas := b if h == a else a
				poly.append([h, bas, (v[h].y - y0) / maxf(v[h].y - v[bas].y, 1e-6)])
		if poly.size() < 3: continue
		var n := []
		for s in poly:
			var cle := "%d_%d" % [s[0], s[1]]
			if not connus.has(cle):
				connus[cle] = pos.size()
				orig.append(s[0])
				pos.append(v[s[0]].lerp(v[s[1]], float(s[2]))); uv.append(uv0[s[0]].lerp(uv0[s[1]], float(s[2])))
			n.append(connus[cle])
		for f in range(1, n.size() - 1): out.append_array([n[0], n[f], n[f + 1]])
	var r := []; r.resize(Mesh.ARRAY_MAX)
	r[Mesh.ARRAY_VERTEX] = pos; r[Mesh.ARRAY_TEX_UV] = uv; r[Mesh.ARRAY_INDEX] = out
	var nor: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
	var n2 := PackedVector3Array()
	for o in orig: n2.append(nor[o])
	r[Mesh.ARRAY_NORMAL] = n2
	if arr[Mesh.ARRAY_TANGENT] != null:
		var tg: PackedFloat32Array = arr[Mesh.ARRAY_TANGENT]; var t2 := PackedFloat32Array()
		for o in orig: t2.append_array(tg.slice(o * 4, o * 4 + 4))
		r[Mesh.ARRAY_TANGENT] = t2
	var par := (arr[Mesh.ARRAY_BONES] as PackedInt32Array).size() / v.size()
	var bo: PackedInt32Array = arr[Mesh.ARRAY_BONES]; var we: PackedFloat32Array = arr[Mesh.ARRAY_WEIGHTS]
	var b2 := PackedInt32Array(); var w2 := PackedFloat32Array()
	for o in orig:
		b2.append_array(bo.slice(o * par, (o + 1) * par)); w2.append_array(we.slice(o * par, (o + 1) * par))
	r[Mesh.ARRAY_BONES] = b2; r[Mesh.ARRAY_WEIGHTS] = w2
	return r
