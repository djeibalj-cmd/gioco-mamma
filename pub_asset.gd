extends RefCounted
# Modelli e texture CC0 (Poly Haven / ambientCG). Quelli del pub del livello 1 stanno in
# res://assets/pub/, quelli degli altri livelli in res://assets/cc0/ (parametro "dove").
# Elenco, link e licenze in CREDITI_ASSET.md. Si scaricano con tools/scarica_cc0.py.
# Se un file manca o non e' stato importato, le funzioni restituiscono null:
# chi le chiama tiene la versione fatta a mano (il livello non si rompe mai).

const DIR := "res://assets/pub/"
const CC0 := "res://assets/cc0/"

static var _tex := {}
static var _mat := {}
static var _scn := {}


static func tex(file: String, dove: String = DIR) -> Texture2D:
	var path := dove + "texture/" + file
	if _tex.has(path):
		return _tex[path]
	var t: Texture2D = null
	if FileAccess.file_exists(path):
		var img := Image.load_from_file(path)
		if img != null and not img.is_empty():
			img.generate_mipmaps()
			t = ImageTexture.create_from_image(img)
	elif ResourceLoader.exists(path):
		t = load(path)
	_tex[path] = t
	return t


# materiale da una texture Poly Haven: <nome>_diff_2k.jpg, _nor_gl_2k.jpg, _arm_2k.jpg (R=AO, G=ruvidita', B=metallo)
static func mat_ph(nome: String, props: Dictionary = {}, dove: String = DIR) -> StandardMaterial3D:
	var key := dove + nome + str(props)
	if _mat.has(key):
		return _mat[key]
	var a := tex(nome + "_diff_2k.jpg", dove)
	if a == null:
		_mat[key] = null
		return null
	var m := StandardMaterial3D.new()
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	m.albedo_texture = a
	var n := tex(nome + "_nor_gl_2k.jpg", dove)
	if n != null:
		m.normal_enabled = true
		m.normal_texture = n
	var o := tex(nome + "_arm_2k.jpg", dove)
	if o != null:
		m.ao_enabled = true
		m.ao_texture = o
		m.ao_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_RED
		m.roughness = 1.0
		m.roughness_texture = o
		m.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GREEN
	for k in props:
		m.set(k, props[k])
	_mat[key] = m
	return m


# materiale da una texture ambientCG: <ID>_2K-JPG_Color / _NormalGL / _Roughness / _Metalness .jpg
static func mat_acg(id: String, props: Dictionary = {}, dove: String = DIR) -> StandardMaterial3D:
	var key := dove + id + str(props)
	if _mat.has(key):
		return _mat[key]
	var base := id + "_2K-JPG_"
	var a := tex(base + "Color.jpg", dove)
	if a == null:
		_mat[key] = null
		return null
	var m := StandardMaterial3D.new()
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	m.albedo_texture = a
	var n := tex(base + "NormalGL.jpg", dove)
	if n != null:
		m.normal_enabled = true
		m.normal_texture = n
	var r := tex(base + "Roughness.jpg", dove)
	if r != null:
		m.roughness = 1.0
		m.roughness_texture = r
		m.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_RED
	var mt := tex(base + "Metalness.jpg", dove)
	if mt != null:
		m.metallic = 1.0
		m.metallic_texture = mt
		m.metallic_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_RED
	for k in props:
		m.set(k, props[k])
	_mat[key] = m
	return m


# un modello glTF di Poly Haven (cartella modelli/<id>/<id>_2k.gltf), gia' istanziato; null se manca
static func modello(id: String, dove: String = DIR) -> Node3D:
	var path := dove + "modelli/%s/%s_2k.gltf" % [id, id]
	if not _scn.has(path):
		var ps: PackedScene = null
		if ResourceLoader.exists(path):
			ps = load(path) as PackedScene
		_scn[path] = ps
	var p: PackedScene = _scn[path]
	if p == null:
		return null
	return p.instantiate() as Node3D


# il cielo HDRI per la luce ambiente e i riflessi (null se manca)
static func hdri(nome: String = "warm_bar", dove: String = DIR) -> Texture2D:
	var path := dove + "hdri/%s_2k.hdr" % nome
	if ResourceLoader.exists(path):
		return load(path) as Texture2D
	return null


# modello portato a un'altezza (m), appoggiato a terra; null se manca
static func modello_alto(id: String, altezza: float, dove: String = CC0) -> Node3D:
	var n := modello(id, dove)
	if n == null:
		return null
	var bb := misura(n)
	var k := altezza / bb.size.y if bb.size.y > 0.001 else 1.0
	n.scale = Vector3.ONE * k
	# base al centro e appoggiata a terra: chi lo usa sposta solo il nodo esterno
	var c := bb.get_center()
	n.position = Vector3(-c.x, -bb.position.y, -c.z) * k
	var su := Node3D.new()
	su.name = id
	su.add_child(n)
	return su


# ingombro del modello (nel suo sistema, senza la sua scala)
static func misura(n: Node3D) -> AABB:
	var bb := AABB()
	var primo := true
	for c in n.find_children("*", "MeshInstance3D", true, false):
		var mi := c as MeshInstance3D
		var a := mi.get_aabb()
		var t := Transform3D.IDENTITY
		var q: Node = mi
		while q != n and q is Node3D:
			t = (q as Node3D).transform * t
			q = q.get_parent()
		a = t * a
		bb = a if primo else bb.merge(a)
		primo = false
	return bb


# applica ombre on/off a tutto il modello (le comparse lontane non servono con le ombre)
static func ombre(n: Node3D, on: bool) -> void:
	for c in n.find_children("*", "GeometryInstance3D", true, false):
		(c as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if on else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
