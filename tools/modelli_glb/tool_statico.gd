extends SceneTree
# Modello statico da GLB (Hyper3D / Meshy, senza scheletro) -> gioco.
#   GLB=modello.glb NOME=auto TRIS=120000 TEX=2048 godot --headless --path . -s tools/modelli_glb/tool_statico.gd
# Scrive assets/modelli/<NOME>_mesh.res (con LOD: da lontano usa meno triangoli) e le texture
# <NOME>_a.jpg (colore), <NOME>_n.png (rilievo), <NOME>_mr.png (metallo/ruvidita').
func _init():
	var src := OS.get_environment("GLB")
	var nome := OS.get_environment("NOME")
	var tris := int(OS.get_environment("TRIS"))
	var texs := int(OS.get_environment("TEX"))
	var doc := GLTFDocument.new(); var st := GLTFState.new()
	print("LOAD ", doc.append_from_file(src, st))
	var gm: GLTFMesh = st.get_meshes()[0]
	var im: ImporterMesh = gm.mesh
	im.generate_lods(25.0, 60.0, [])
	var arr: Array = im.get_surface_arrays(0)
	var base: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
	print("tris ", base.size() / 3)
	var lods := {}
	var scelto := -1
	for i in im.get_surface_lod_count(0):
		var ix := im.get_surface_lod_indices(0, i)
		print("lod ", i, " tris ", ix.size() / 3, " dist ", im.get_surface_lod_size(0, i))
		if scelto < 0 and ix.size() / 3 <= tris:
			scelto = i
			base = ix
		elif scelto >= 0:
			lods[im.get_surface_lod_size(0, i)] = ix
	if scelto < 0 and base.size() / 3 > tris:
		print("nessun LOD sotto il limite: uso l'originale")
	arr[Mesh.ARRAY_INDEX] = base
	var am := ArrayMesh.new()
	var fmt := Mesh.ARRAY_FORMAT_VERTEX | Mesh.ARRAY_FORMAT_NORMAL | Mesh.ARRAY_FORMAT_TEX_UV | Mesh.ARRAY_FORMAT_INDEX
	var a2 := []
	a2.resize(Mesh.ARRAY_MAX)
	for k in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL, Mesh.ARRAY_TANGENT, Mesh.ARRAY_TEX_UV, Mesh.ARRAY_INDEX]:
		a2[k] = arr[k]
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a2, [], lods)
	print("base tris ", base.size() / 3, " lods ", lods.size())
	var aabb := am.get_aabb()
	print("AABB ", aabb)
	print("SAVE MESH ", ResourceSaver.save(am, "res://assets/modelli/%s_mesh.res" % nome, ResourceSaver.FLAG_COMPRESS))
	var mat = im.get_surface_material(0)
	if mat is BaseMaterial3D:
		var bm := mat as BaseMaterial3D
		var coppie := [[bm.albedo_texture, "_a.jpg"], [bm.normal_texture, "_n.png"], [bm.metallic_texture if bm.metallic_texture else bm.roughness_texture, "_mr.png"]]
		for c in coppie:
			if c[0] == null:
				print("manca ", c[1])
				continue
			var img: Image = (c[0] as Texture2D).get_image()
			if img.is_compressed():
				img.decompress()
			print("tex ", c[1], " ", img.get_size())
			if img.get_width() > texs:
				img.resize(texs, texs, Image.INTERPOLATE_LANCZOS)
			var p := "res://assets/modelli/%s%s" % [nome, c[1]]
			if String(c[1]).ends_with(".jpg"):
				img.save_jpg(p, 0.92)
			else:
				img.save_png(p)
		print("metallic ", bm.metallic, " rough ", bm.roughness, " albedo ", bm.albedo_color)
	quit()
