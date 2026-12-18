extends RefCounted
# Modelli e texture CC0 del pub del livello 1 (Poly Haven / ambientCG), in res://assets/pub/.
# Elenco, link e licenze in CREDITI_ASSET.md.
# Se un file manca o non e' stato importato, le funzioni restituiscono null:
# chi le chiama tiene la versione fatta a mano (il livello non si rompe mai).

const DIR := "res://assets/pub/"

static var _tex := {}
static var _mat := {}
static var _scn := {}


static func tex(file: String) -> Texture2D:
	if _tex.has(file):
		return _tex[file]
	var path := DIR + "texture/" + file
	var t: Texture2D = null
	if FileAccess.file_exists(path):
		var img := Image.load_from_file(path)
		if img != null and not img.is_empty():
			img.generate_mipmaps()
			t = ImageTexture.create_from_image(img)
	elif ResourceLoader.exists(path):
		t = load(path)
	_tex[file] = t
	return t


# materiale da una texture Poly Haven: <nome>_diff_2k.jpg, _nor_gl_2k.jpg, _arm_2k.jpg (R=AO, G=ruvidita', B=metallo)
static func mat_ph(nome: String, props: Dictionary = {}) -> StandardMaterial3D:
	var key := nome + str(props)
	if _mat.has(key):
		return _mat[key]
	var a := tex(nome + "_diff_2k.jpg")
	if a == null:
		_mat[key] = null
		return null
	var m := StandardMaterial3D.new()
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	m.albedo_texture = a
	var n := tex(nome + "_nor_gl_2k.jpg")
	if n != null:
		m.normal_enabled = true
		m.normal_texture = n
	var o := tex(nome + "_arm_2k.jpg")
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
static func mat_acg(id: String, props: Dictionary = {}) -> StandardMaterial3D:
	var key := id + str(props)
	if _mat.has(key):
		return _mat[key]
	var base := id + "_2K-JPG_"
	var a := tex(base + "Color.jpg")
	if a == null:
		_mat[key] = null
		return null
	var m := StandardMaterial3D.new()
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	m.albedo_texture = a
	var n := tex(base + "NormalGL.jpg")
	if n != null:
		m.normal_enabled = true
		m.normal_texture = n
	var r := tex(base + "Roughness.jpg")
	if r != null:
		m.roughness = 1.0
		m.roughness_texture = r
		m.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_RED
	var mt := tex(base + "Metalness.jpg")
	if mt != null:
		m.metallic = 1.0
		m.metallic_texture = mt
		m.metallic_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_RED
	for k in props:
		m.set(k, props[k])
	_mat[key] = m
	return m


# un modello glTF di Poly Haven (cartella modelli/<id>/<id>_2k.gltf), gia' istanziato; null se manca
static func modello(id: String) -> Node3D:
	if not _scn.has(id):
		var path := DIR + "modelli/%s/%s_2k.gltf" % [id, id]
		var ps: PackedScene = null
		if ResourceLoader.exists(path):
			ps = load(path) as PackedScene
		_scn[id] = ps
	var p: PackedScene = _scn[id]
	if p == null:
		return null
	return p.instantiate() as Node3D


# il cielo HDRI per la luce ambiente e i riflessi (null se manca)
static func hdri() -> Texture2D:
	var path := DIR + "hdri/warm_bar_2k.hdr"
	if ResourceLoader.exists(path):
		return load(path) as Texture2D
	return null
