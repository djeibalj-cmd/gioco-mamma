extends SceneTree
# costruisce il Lucifero di Hyper3D per il gioco: mesh alleggerita con le ossa nuove (ali, coda), ossa in JSON, texture
func _init():
	var rig := OS.get_environment("RIG")
	var src := OS.get_environment("GLB")
	var f := FileAccess.open(rig + "/finale.bin", FileAccess.READ)
	var n := f.get_32()
	var ni := f.get_32()
	var bufs := []
	for i in 6:
		var L := f.get_32()
		bufs.append(f.get_buffer(L))
	var v := (bufs[0] as PackedByteArray).to_float32_array()
	var nr := (bufs[1] as PackedByteArray).to_float32_array()
	var uvf := (bufs[2] as PackedByteArray).to_float32_array()
	var verts := PackedVector3Array(); var norms := PackedVector3Array(); var uvs := PackedVector2Array()
	verts.resize(n); norms.resize(n); uvs.resize(n)
	for i in n:
		verts[i] = Vector3(v[i * 3], v[i * 3 + 1], v[i * 3 + 2])
		norms[i] = Vector3(nr[i * 3], nr[i * 3 + 1], nr[i * 3 + 2]).normalized()
		uvs[i] = Vector2(uvf[i * 2], uvf[i * 2 + 1])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_NORMAL] = norms
	arr[Mesh.ARRAY_TEX_UV] = uvs
	arr[Mesh.ARRAY_BONES] = (bufs[3] as PackedByteArray).to_int32_array()
	arr[Mesh.ARRAY_WEIGHTS] = (bufs[4] as PackedByteArray).to_float32_array()
	arr[Mesh.ARRAY_INDEX] = (bufs[5] as PackedByteArray).to_int32_array()
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, 0)  # niente compressione: con la pelle animata la mesh esplode
	print("SAVE MESH ", ResourceSaver.save(am, "res://assets/lucifero/lucifero_mesh.res", ResourceSaver.FLAG_COMPRESS))
	# ossa: quelle del glb + le nuove
	var doc := GLTFDocument.new(); var st := GLTFState.new()
	doc.append_from_file(src, st)
	var scn := doc.generate_scene(st)
	var sk: Skeleton3D = scn.find_children("*", "Skeleton3D", true, false)[0]
	var mi: MeshInstance3D = scn.find_children("*", "MeshInstance3D", true, false)[0]
	var nuove: Array = JSON.parse_string(FileAccess.get_file_as_string(rig + "/nuove_ossa.json"))
	for nb in nuove:
		var bi := sk.get_bone_count()
		sk.add_bone(nb["name"])
		sk.set_bone_parent(bi, int(nb["parent"]))
		var gp := sk.get_bone_global_rest(int(nb["parent"]))
		var p: Array = nb["pos"]
		var g := Transform3D(Basis.IDENTITY, Vector3(p[0], p[1], p[2]))
		sk.set_bone_rest(bi, gp.affine_inverse() * g)
	var bones := []
	for b in sk.get_bone_count():
		var r := sk.get_bone_rest(b)
		bones.append({"name": sk.get_bone_name(b), "parent": sk.get_bone_parent(b), "rest": _t(r), "bind": _t(sk.get_bone_global_rest(b).affine_inverse())})
	# per le ossa originali uso le pose di bind del glb (esatte)
	var skin: Skin = mi.skin
	for i in skin.get_bind_count():
		var bb := skin.get_bind_bone(i)
		if bb >= 0 and bb < bones.size():
			bones[bb]["bind"] = _t(skin.get_bind_pose(i))
	print("bind count ", skin.get_bind_count(), " bones ", bones.size(), " bind0 bone ", skin.get_bind_bone(0), " name ", skin.get_bind_name(0))
	var jf := FileAccess.open("res://assets/lucifero/lucifero_ossa.json", FileAccess.WRITE)
	jf.store_string(JSON.stringify(bones))
	jf.close()
	# texture
	var m = st.get_materials()[0]
	if m is BaseMaterial3D:
		var bm: BaseMaterial3D = m
		bm.albedo_texture.get_image().save_png("res://assets/lucifero/lucifero_a.png")
		bm.normal_texture.get_image().save_png("res://assets/lucifero/lucifero_n.png")
		bm.roughness_texture.get_image().save_png("res://assets/lucifero/lucifero_mr.png")
		print("TEX OK")
	quit()


func _t(t: Transform3D) -> Array:
	return [t.basis.x.x, t.basis.x.y, t.basis.x.z, t.basis.y.x, t.basis.y.y, t.basis.y.z, t.basis.z.x, t.basis.z.y, t.basis.z.z, t.origin.x, t.origin.y, t.origin.z]
