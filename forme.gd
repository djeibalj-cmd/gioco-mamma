extends RefCounted
# Funzioni di base per il 3D: materiali PBR dalle texture in assets/tex
# e forme generate col codice (tornio, primitive). Tutto statico: si usa come
#   const Forme := preload("res://forme.gd")
#   Forme.mat("legno", {...})

const TEX_DIR := "res://assets/tex/"

static var _tex := {}
static var _mat := {}
static var _mesh := {}


# ------------------------------------------------------------ texture e materiali

static func tex(file: String) -> Texture2D:
	if _tex.has(file):
		return _tex[file]
	var path := TEX_DIR + file
	var t: Texture2D = null
	if FileAccess.file_exists(path):
		# caricamento diretto con mipmap (qualita' migliore sulle superfici lontane)
		var img := Image.load_from_file(path)
		if img != null and not img.is_empty():
			img.generate_mipmaps()
			t = ImageTexture.create_from_image(img)
	elif ResourceLoader.exists(path):
		t = load(path)
	_tex[file] = t
	return t


# Crea (o riprende dalla cache) un materiale PBR.
#   base: prefisso dei file (es. "legno" -> legno_a.jpg, legno_n.png, legno_o.png), "" = nessuna texture
#   props: proprieta' di StandardMaterial3D da impostare (impostate con set(), un nome sbagliato non blocca il gioco)
static func mat(key: String, base: String, props: Dictionary = {}) -> StandardMaterial3D:
	if _mat.has(key):
		return _mat[key]
	var m := StandardMaterial3D.new()
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	if base != "":
		var a := tex(base + "_a.jpg")
		if a != null:
			m.albedo_texture = a
		var n := tex(base + "_n.png")
		if n != null:
			m.normal_enabled = true
			m.normal_texture = n
		var o := tex(base + "_o.png")
		if o != null:
			m.roughness_texture = o
			m.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GREEN
			m.roughness = 1.0
			m.ao_enabled = true
			m.ao_texture = o
			m.ao_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_RED
	for k in props:
		m.set(k, props[k])
	_mat[key] = m
	return m


static func put(o: Object, props: Dictionary) -> void:
	for k in props:
		o.set(k, props[k])


# ------------------------------------------------------------ primitive

static func box(sx: float, sy: float, sz: float) -> BoxMesh:
	var k := "box%.3f_%.3f_%.3f" % [sx, sy, sz]
	if _mesh.has(k):
		return _mesh[k]
	var m := BoxMesh.new()
	m.size = Vector3(sx, sy, sz)
	_mesh[k] = m
	return m


static func cyl(r_top: float, r_bot: float, h: float, seg: int = 24) -> CylinderMesh:
	var k := "cyl%.4f_%.4f_%.4f_%d" % [r_top, r_bot, h, seg]
	if _mesh.has(k):
		return _mesh[k]
	var m := CylinderMesh.new()
	m.top_radius = r_top
	m.bottom_radius = r_bot
	m.height = h
	m.radial_segments = seg
	m.rings = 1
	_mesh[k] = m
	return m


static func sphere(r: float, seg: int = 16) -> SphereMesh:
	var k := "sph%.4f_%d" % [r, seg]
	if _mesh.has(k):
		return _mesh[k]
	var m := SphereMesh.new()
	m.radius = r
	m.height = r * 2.0
	m.radial_segments = seg
	m.rings = maxi(4, seg / 2)
	_mesh[k] = m
	return m


static func capsule(r: float, h: float) -> CapsuleMesh:
	var k := "cap%.4f_%.4f" % [r, h]
	if _mesh.has(k):
		return _mesh[k]
	var m := CapsuleMesh.new()
	m.radius = r
	m.height = maxf(h, r * 2.0 + 0.001)
	m.radial_segments = 16
	m.rings = 6
	_mesh[k] = m
	return m


static func quad(w: float, h: float) -> QuadMesh:
	var k := "quad%.3f_%.3f" % [w, h]
	if _mesh.has(k):
		return _mesh[k]
	var m := QuadMesh.new()
	m.size = Vector2(w, h)
	_mesh[k] = m
	return m


static func plane(w: float, d: float) -> PlaneMesh:
	var k := "plane%.3f_%.3f" % [w, d]
	if _mesh.has(k):
		return _mesh[k]
	var m := PlaneMesh.new()
	m.size = Vector2(w, d)
	_mesh[k] = m
	return m


# Aggiunge una MeshInstance3D a parent. rot in gradi.
static func mi(parent: Node, mesh: Mesh, material: Material, pos: Vector3 = Vector3.ZERO, rot: Vector3 = Vector3.ZERO, scl: Vector3 = Vector3.ONE, shadow: bool = true) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.mesh = mesh
	if material != null:
		n.material_override = material
	n.position = pos
	n.rotation_degrees = rot
	n.scale = scl
	if not shadow:
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(n)
	return n


# ------------------------------------------------------------ tornio (oggetti rotondi)

# profile: punti (raggio, altezza) dal fondo esterno verso la cima e poi verso l'interno
# (cosi' le normali escono verso fuori). uv_m > 0: texture ripetuta ogni uv_m metri.
# ripple: ondulazione del bordo (tovaglie, insalata), ripple_n onde per giro.
static func lathe(key: String, profile: PackedVector2Array, segments: int = 32, uv_m: float = 0.0, ripple: float = 0.0, ripple_n: int = 0) -> ArrayMesh:
	if key != "" and _mesh.has(key):
		return _mesh[key]
	var n := profile.size()
	var lens := PackedFloat32Array()
	lens.resize(n)
	var total := 0.0
	var rmax := 0.0
	for i in n:
		if i > 0:
			total += profile[i].distance_to(profile[i - 1])
		lens[i] = total
		rmax = maxf(rmax, profile[i].x)
	total = maxf(total, 0.0001)
	var segn: Array[Vector2] = []
	for i in n - 1:
		var d := profile[i + 1] - profile[i]
		segn.append(Vector2(d.y, -d.x).normalized())
	var cos_hard := cos(deg_to_rad(45.0))
	var u_rep := 1.0
	if uv_m > 0.0:
		u_rep = maxf(1.0, roundf(TAU * rmax / uv_m))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for s in segments:
		var a0 := TAU * float(s) / float(segments)
		var a1 := TAU * float(s + 1) / float(segments)
		var u0 := float(s) / float(segments) * u_rep
		var u1 := float(s + 1) / float(segments) * u_rep
		for i in n - 1:
			var sn: Vector2 = segn[i]
			var n0 := sn
			var n1 := sn
			if i > 0 and segn[i - 1].dot(sn) > cos_hard:
				n0 = (segn[i - 1] + sn).normalized()
			if i < n - 2 and segn[i + 1].dot(sn) > cos_hard:
				n1 = (segn[i + 1] + sn).normalized()
			var v0 := lens[i] / total
			var v1 := lens[i + 1] / total
			if uv_m > 0.0:
				v0 = lens[i] / uv_m
				v1 = lens[i + 1] / uv_m
			var p00 := _lp(profile[i], a0, ripple, ripple_n)
			var p10 := _lp(profile[i], a1, ripple, ripple_n)
			var p01 := _lp(profile[i + 1], a0, ripple, ripple_n)
			var p11 := _lp(profile[i + 1], a1, ripple, ripple_n)
			var q00 := _ln(n0, a0)
			var q10 := _ln(n0, a1)
			var q01 := _ln(n1, a0)
			var q11 := _ln(n1, a1)
			# triangoli in senso orario visti da fuori (convenzione di Godot)
			_v(st, p11, q11, Vector2(u1, v1))
			_v(st, p01, q01, Vector2(u0, v1))
			_v(st, p00, q00, Vector2(u0, v0))
			_v(st, p11, q11, Vector2(u1, v1))
			_v(st, p00, q00, Vector2(u0, v0))
			_v(st, p10, q10, Vector2(u1, v0))
	if ripple > 0.0:
		st.generate_normals()
	st.generate_tangents()
	var mesh := st.commit()
	if key != "":
		_mesh[key] = mesh
	return mesh


static func _lp(p: Vector2, a: float, ripple: float, rn: int) -> Vector3:
	var r := p.x * (1.0 + ripple * sin(float(rn) * a))
	return Vector3(r * cos(a), p.y, r * sin(a))


static func _ln(nn: Vector2, a: float) -> Vector3:
	return Vector3(nn.x * cos(a), nn.y, nn.x * sin(a)).normalized()


static func _v(st: SurfaceTool, p: Vector3, nrm: Vector3, uv: Vector2) -> void:
	st.set_normal(nrm)
	st.set_uv(uv)
	st.add_vertex(p)


static func pts(arr: Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for p in arr:
		out.append(Vector2(p[0], p[1]))
	return out


# ------------------------------------------------------------ audio

const AUDIO_DIR := "res://assets/audio/"


static func audio(file: String) -> AudioStream:
	var path := AUDIO_DIR + file
	if ResourceLoader.exists(path):
		return load(path)
	return null


# Crea un AudioStreamPlayer (loop = true per musica e ambienti .ogg).
static func player(parent: Node, file: String, db: float, loop: bool = false) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	var st: AudioStream = null
	if file != "":
		st = audio(file)
	if st != null:
		if loop:
			st.set("loop", true)
		p.stream = st
	p.volume_db = db
	parent.add_child(p)
	return p


# Suona un effetto "usa e getta" (si elimina da solo a fine suono).
static func sfx(parent: Node, file: String, db: float = 0.0, pitch: float = 1.0) -> void:
	var st := audio(file)
	if st == null:
		return
	var p := AudioStreamPlayer.new()
	p.stream = st
	p.volume_db = db
	p.pitch_scale = pitch
	parent.add_child(p)
	p.finished.connect(p.queue_free)
	p.play()
