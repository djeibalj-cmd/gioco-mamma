extends SceneTree
# Personaggio da GLB con scheletro (Hyper3D: 52 ossa stile Mixamo, texture PBR) -> gioco.
#   GLB=modello.glb NOME=mamma TRIS=60000 TEX=2048 godot --headless --path . -s tools/modelli_glb/tool_rig.gd
# Scrive in assets/modelli/:
#   <NOME>_rig.res    mesh alleggerita con pelle animata (ossa e pesi; NON compressa: con la pelle si rompe)
#   <NOME>_ossa.json  ossa: nome, padre, riposo, bind
#   <NOME>_a.jpg / _n.png / _mr.png  texture
func _init():
	var src := OS.get_environment("GLB")
	var nome := OS.get_environment("NOME")
	var tris := int(OS.get_environment("TRIS"))
	var texs := int(OS.get_environment("TEX"))
	var doc := GLTFDocument.new(); var st := GLTFState.new()
	print("LOAD ", doc.append_from_file(src, st))
	var gm: GLTFMesh = st.get_meshes()[0]
	var im: ImporterMesh = gm.mesh
	var fmt := im.get_surface_format(0)
	im.generate_lods(25.0, 60.0, [])
	var arr: Array = im.get_surface_arrays(0)
	var base: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
	for i in im.get_surface_lod_count(0):
		var ix := im.get_surface_lod_indices(0, i)
		print("lod ", i, " tris ", ix.size() / 3)
		# il primo LOD sotto TRIS; se nessuno ci arriva, il piu' leggero
		if base.size() / 3 > tris and ix.size() < base.size():
			base = ix
	# scena generata: scheletro e skin (per tradurre gli indici delle ossa della mesh in ossa dello scheletro)
	var scn := doc.generate_scene(st)
	var sk: Skeleton3D = scn.find_children("*", "Skeleton3D", true, false)[0]
	var mi: MeshInstance3D = scn.find_children("*", "MeshInstance3D", true, false)[0]
	print("mi xform ", mi.transform, " skel xform ", sk.transform)
	var skin: Skin = mi.skin
	var mappa := PackedInt32Array()
	mappa.resize(skin.get_bind_count())
	for i in skin.get_bind_count():
		var bb := skin.get_bind_bone(i)
		if bb < 0:
			bb = sk.find_bone(skin.get_bind_name(i))
		mappa[i] = bb
	var bones_in: PackedInt32Array = PackedInt32Array(arr[Mesh.ARRAY_BONES])
	for i in bones_in.size():
		bones_in[i] = mappa[bones_in[i]]
	# tengo solo i vertici usati dal LOD scelto
	var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var nb := bones_in.size() / verts.size()
	var usato := PackedInt32Array()
	usato.resize(verts.size())
	usato.fill(-1)
	var nv := 0
	for idx in base:
		if usato[idx] < 0:
			usato[idx] = nv
			nv += 1
	var v2 := PackedVector3Array(); v2.resize(nv)
	var n2 := PackedVector3Array(); n2.resize(nv)
	var u2 := PackedVector2Array(); u2.resize(nv)
	var b2 := PackedInt32Array(); b2.resize(nv * nb)
	var w2 := PackedFloat32Array(); w2.resize(nv * nb)
	var norms: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
	var uvs: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV]
	var ws := PackedFloat32Array(arr[Mesh.ARRAY_WEIGHTS])
	for i in verts.size():
		var j := usato[i]
		if j < 0:
			continue
		v2[j] = verts[i]
		n2[j] = norms[i]
		u2[j] = uvs[i]
		for k in nb:
			b2[j * nb + k] = bones_in[i * nb + k]
			w2[j * nb + k] = ws[i * nb + k]
	var ix2 := PackedInt32Array(); ix2.resize(base.size())
	for i in base.size():
		ix2[i] = usato[base[i]]
	var a2 := []
	a2.resize(Mesh.ARRAY_MAX)
	a2[Mesh.ARRAY_VERTEX] = v2
	a2[Mesh.ARRAY_NORMAL] = n2
	a2[Mesh.ARRAY_TEX_UV] = u2
	a2[Mesh.ARRAY_BONES] = b2
	a2[Mesh.ARRAY_WEIGHTS] = w2
	a2[Mesh.ARRAY_INDEX] = ix2
	var am := ArrayMesh.new()
	var flags := fmt & Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a2, [], {}, flags)
	print("vertici ", nv, " triangoli ", ix2.size() / 3, " ossa/vertice ", nb, " aabb ", am.get_aabb())
	print("SAVE MESH ", ResourceSaver.save(am, "res://assets/modelli/%s_rig.res" % nome, ResourceSaver.FLAG_COMPRESS))
	var bones := []
	for b in sk.get_bone_count():
		bones.append({"name": sk.get_bone_name(b), "parent": sk.get_bone_parent(b), "rest": _t(sk.get_bone_rest(b)), "bind": _t(sk.get_bone_global_rest(b).affine_inverse())})
	for i in skin.get_bind_count():
		if mappa[i] >= 0:
			bones[mappa[i]]["bind"] = _t(skin.get_bind_pose(i))
	for nm in ["Hips", "Head", "LeftHand", "RightHand", "LeftFoot", "RightFoot", "LeftArm", "LeftUpLeg"]:
		var b := sk.find_bone(nm)
		print(nm, " ", sk.get_bone_global_rest(b).origin, " Y=", sk.get_bone_global_rest(b).basis.y)
	var jf := FileAccess.open("res://assets/modelli/%s_ossa.json" % nome, FileAccess.WRITE)
	jf.store_string(JSON.stringify(bones))
	jf.close()
	var mat = im.get_surface_material(0)
	if mat is BaseMaterial3D:
		var bm := mat as BaseMaterial3D
		for c in [[bm.albedo_texture, "_a.jpg"], [bm.normal_texture, "_n.png"], [bm.metallic_texture if bm.metallic_texture else bm.roughness_texture, "_mr.png"]]:
			if c[0] == null:
				print("manca ", c[1])
				continue
			var img: Image = (c[0] as Texture2D).get_image()
			if img.is_compressed():
				img.decompress()
			if img.get_width() > texs:
				img.resize(texs, texs, Image.INTERPOLATE_LANCZOS)
			var p := "res://assets/modelli/%s%s" % [nome, c[1]]
			if String(c[1]).ends_with(".jpg"):
				img.save_jpg(p, 0.92)
			else:
				img.save_png(p)
	quit()


func _t(t: Transform3D) -> Array:
	return [t.basis.x.x, t.basis.x.y, t.basis.x.z, t.basis.y.x, t.basis.y.y, t.basis.y.z, t.basis.z.x, t.basis.z.y, t.basis.z.z, t.origin.x, t.origin.y, t.origin.z]
