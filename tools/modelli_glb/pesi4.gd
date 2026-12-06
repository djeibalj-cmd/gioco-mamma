extends SceneTree
# Riduce i rig dei personaggi veri da 8 a 4 ossa per vertice (piu' leggeri e compatibili con tutte le schede video).
# Uso: godot --path . --rendering-driver vulkan -s tools/modelli_glb/pesi4.gd
func _init():
	for n in ["mamma", "figlio", "zia", "giulia", "archivista"]:
		var p: String = "res://assets/modelli/" + n + "_rig.res"
		if not ResourceLoader.exists(p):
			continue
		var m := load(p) as ArrayMesh
		var out := ArrayMesh.new()
		for s in m.get_surface_count():
			var fmt: int = m.surface_get_format(s)
			if not (fmt & Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS):
				print(n, " gia' a 4 ossa")
				out = null
				break
			var a := m.surface_get_arrays(s)
			var b: PackedInt32Array = a[Mesh.ARRAY_BONES]
			var w: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
			var nv := b.size() / 8
			var b4 := PackedInt32Array()
			var w4 := PackedFloat32Array()
			b4.resize(nv * 4)
			w4.resize(nv * 4)
			for v in nv:
				var idx := []
				for k in 8:
					idx.append([w[v * 8 + k], b[v * 8 + k]])
				idx.sort_custom(func(x, y): return x[0] > y[0])
				var tot := 0.0
				for k in 4:
					tot += idx[k][0]
				for k in 4:
					b4[v * 4 + k] = idx[k][1]
					w4[v * 4 + k] = idx[k][0] / tot if tot > 0.0 else (1.0 if k == 0 else 0.0)
			a[Mesh.ARRAY_BONES] = b4
			a[Mesh.ARRAY_WEIGHTS] = w4
			if a[Mesh.ARRAY_TANGENT] == null:
				var st := SurfaceTool.new()
				st.create_from_arrays(a)
				st.generate_tangents()
				a = st.commit_to_arrays()
			out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		if out != null:
			print(n, " -> ", ResourceSaver.save(out, p, ResourceSaver.FLAG_COMPRESS))
	quit()
