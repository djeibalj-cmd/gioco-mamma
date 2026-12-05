extends SceneTree
# carica il glb con lo scheletro, genera i LOD e salva: vertici, normali, uv, ossa/pesi, indici LOD1, scheletro (rest globali)
func _init():
	var src := OS.get_environment("GLB")
	var outd := OS.get_environment("OUT")
	var doc := GLTFDocument.new(); var st := GLTFState.new()
	print("LOAD ", doc.append_from_file(src, st))
	var gm: GLTFMesh = st.get_meshes()[0]
	var im: ImporterMesh = gm.mesh
	var arr: Array = im.get_surface_arrays(0)
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var bones = arr[Mesh.ARRAY_BONES]
	var w = arr[Mesh.ARRAY_WEIGHTS]
	print("verts ", v.size(), " bones/v ", (bones.size() / v.size()) if bones else -1, " fmt ", im.get_surface_format(0))
	im.generate_lods(25.0, 60.0, [])
	arr = im.get_surface_arrays(0)
	v = arr[Mesh.ARRAY_VERTEX]
	bones = arr[Mesh.ARRAY_BONES]
	w = arr[Mesh.ARRAY_WEIGHTS]
	print("verts dopo lod ", v.size())
	for i in im.get_surface_lod_count(0):
		print("lod ", i, " tris ", im.get_surface_lod_indices(0, i).size() / 3)
	var f := FileAccess.open(outd + "/rig.bin", FileAccess.WRITE)
	f.store_32(v.size())
	var bi := PackedInt32Array(bones)
	var bw := PackedFloat32Array(w)
	f.store_32(bi.size() / v.size())
	for buf in [v.to_byte_array(), (arr[Mesh.ARRAY_NORMAL] as PackedVector3Array).to_byte_array(), (arr[Mesh.ARRAY_TEX_UV] as PackedVector2Array).to_byte_array(), bi.to_byte_array(), bw.to_byte_array()]:
		f.store_32((buf as PackedByteArray).size())
		f.store_buffer(buf)
	var nl := im.get_surface_lod_count(0)
	f.store_32(nl)
	for i in nl:
		var ix := im.get_surface_lod_indices(0, i)
		f.store_32(ix.size()); f.store_buffer(ix.to_byte_array())
	f.close()
	# scheletro (dalla scena generata)
	var skel_info := {}
	var scn := doc.generate_scene(st)
	var godot_skel: Skeleton3D = scn.find_children("*", "Skeleton3D", true, false)[0]
	var mi: MeshInstance3D = scn.find_children("*", "MeshInstance3D", true, false)[0]
	print("skel path ", scn.get_path_to(godot_skel), " mesh ", scn.get_path_to(mi), " mi xform ", mi.transform, " skel xform ", godot_skel.transform)
	var names := []
	for b in godot_skel.get_bone_count():
		var gr := godot_skel.get_bone_global_rest(b)
		names.append({"name": godot_skel.get_bone_name(b), "parent": godot_skel.get_bone_parent(b), "rest": var_to_str(godot_skel.get_bone_rest(b)), "grest": var_to_str(gr), "grest_o": [gr.origin.x, gr.origin.y, gr.origin.z]})
	skel_info["bones"] = names
	var sk: Skin = mi.skin
	var binds := []
	for i in sk.get_bind_count():
		binds.append({"name": sk.get_bind_name(i), "bone": sk.get_bind_bone(i), "pose": var_to_str(sk.get_bind_pose(i))})
	skel_info["binds"] = binds
	var jf := FileAccess.open(outd + "/rig.json", FileAccess.WRITE)
	jf.store_string(JSON.stringify(skel_info, " "))
	jf.close()
	quit()
