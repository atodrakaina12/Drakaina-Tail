extends SceneTree
## Outil (hors jeu) : convertit la géométrie fixe exportée de la 1.5.0 (geo.bin) en maillages Godot
## triés par matière (pavés, pierre, enduit, bois, peinture, métal, tuiles, lumières, feuillage, eau).
## godot --headless --path . --script tools/bake_geo.gd

const KINDS := ["pave", "stone", "plaster", "wood", "paint", "metal", "roof", "glow", "leaf", "water"]

func _kind(c: Color, wv: int, ny: float, above: float) -> String:
	if wv < 0: return "glow"
	if wv > 0: return "leaf"
	var hh := c.h * 360.0; var s := c.s; var v := c.v
	if hh > 170.0 and hh < 215.0 and s > 0.35 and v > 0.45 and ny > 0.95: return "water"
	if ny > 0.96 and above < 0.7 and s < 0.35: return "pave"
	if v < 0.2: return "metal"
	if ny > 0.25 and ny < 0.96 and above > 3.5 and s > 0.3: return "roof"
	if hh >= 12.0 and hh <= 48.0 and s > 0.3 and v < 0.62: return "wood"
	if s < 0.16: return "stone"
	if v > 0.72 and s < 0.38: return "plaster"
	return "paint"

func _init():
	WD.load_all()
	var raw := FileAccess.get_file_as_bytes("res://assets/world/geo.bin")
	var n := raw.decode_u32(0); var off := 4
	var root := Node3D.new(); root.name = "Geo"
	var total := 0
	var counts := {}
	for k in KINDS: counts[k] = 0
	for ci in n:
		var cx := raw.decode_float(off); var cz := raw.decode_float(off + 4); var nv := raw.decode_u32(off + 8); off += 12
		var pos := raw.slice(off, off + nv * 12).to_float32_array(); off += nv * 12
		var col := raw.slice(off, off + nv * 4); off += nv * 4
		var center := Vector3(cx, 0.0, cz)
		var bufs := {}
		var lo := Vector3(1e9, 1e9, 1e9); var hi := -lo
		for t in nv / 3:
			var p0 := Vector3(pos[t * 9], pos[t * 9 + 1], pos[t * 9 + 2])
			var p1 := Vector3(pos[t * 9 + 3], pos[t * 9 + 4], pos[t * 9 + 5])
			var p2 := Vector3(pos[t * 9 + 6], pos[t * 9 + 7], pos[t * 9 + 8])
			var nr := (p1 - p0).cross(p2 - p0)
			if nr.length_squared() < 1e-10: continue
			nr = nr.normalized()
			var cb := t * 12
			var c := Color8(col[cb], col[cb + 1], col[cb + 2])
			var wv := col[cb + 3]
			if wv > 127: wv -= 256
			var cen := (p0 + p1 + p2) / 3.0
			var above := cen.y - WD.h0(cen.x, cen.z)
			var k := _kind(c, wv, absf(nr.y), above)
			counts[k] += 1
			if not bufs.has(k): bufs[k] = [[], [], []]
			var b: Array = bufs[k]
			var lc := c.srgb_to_linear()
			lc.a = clampf(absf(float(wv)) / 50.0, 0.0, 1.0)
			# Godot : faces avant dans le sens horaire -> on inverse l'ordre
			for p in [p0, p2, p1]:
				(b[0] as Array).append(p - center)
				(b[1] as Array).append(nr)
				(b[2] as Array).append(lc)
				lo = lo.min(p); hi = hi.max(p)
		if bufs.is_empty(): continue
		var m := ArrayMesh.new()
		for k in KINDS:
			if not bufs.has(k): continue
			var arr := []; arr.resize(Mesh.ARRAY_MAX)
			arr[Mesh.ARRAY_VERTEX] = PackedVector3Array(bufs[k][0]); arr[Mesh.ARRAY_NORMAL] = PackedVector3Array(bufs[k][1]); arr[Mesh.ARRAY_COLOR] = PackedColorArray(bufs[k][2])
			m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
			m.surface_set_name(m.get_surface_count() - 1, k)
			total += (bufs[k][0] as Array).size() / 3
		var mi := MeshInstance3D.new(); mi.name = "c%d" % ci; mi.mesh = m
		mi.position = center
		root.add_child(mi); mi.owner = root
		mi.set_meta("size", (hi - lo).length())
		mi.set_meta("top", hi.y)
	var ps := PackedScene.new(); ps.pack(root)
	var err := ResourceSaver.save(ps, "res://assets/world/geo.scn", ResourceSaver.FLAG_COMPRESS)
	print("géométrie : ", root.get_child_count(), " morceaux, ", total, " triangles, ", counts, " -> ", err)
	quit()
