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
	if base == "" and not props.get("liscio", false):
		_dettaglio(m, props)
	_mat[key] = m
	return m


# Passata di realismo: un materiale "a tinta unita" (nessuna texture) sembra plastica stampata.
# Gli si aggiunge da solo un micro-dettaglio neutro: polvere e macchie leggere nel colore, grana e
# piccole ammaccature nel rilievo, ruvidita' che varia. Proiezione triplanare: niente UV da sistemare.
# Esclusi: materiali con texture, trasparenti, senza luce (schermi, cartelli), luminosi, specchi.
# Per escluderne uno a mano: props "liscio": true.
static func _dettaglio(m: StandardMaterial3D, props: Dictionary) -> void:
	if m.albedo_texture != null or m.shading_mode == BaseMaterial3D.SHADING_MODE_UNSHADED:
		return
	if m.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED or m.emission_enabled:
		return
	if m.metallic > 0.85 and m.roughness < 0.12:
		return
	var tree := Engine.get_main_loop() as SceneTree
	var imp = tree.root.get_node_or_null("Impostazioni") if tree != null else null
	if imp != null and imp.qualita_livelli() < 1:
		return     # qualita' bassa: niente texture in piu' (PC deboli)
	var sc: float = props.get("dettaglio_scala", 1.7)
	m.uv1_triplanar = true
	m.uv1_scale = Vector3(sc, sc, sc)
	m.albedo_texture = tex("dettaglio_a.jpg")
	m.normal_enabled = true
	m.normal_texture = tex("dettaglio_n.png")
	m.normal_scale = 0.22 if m.metallic < 0.5 else 0.1
	m.roughness_texture = tex("dettaglio_o.png")
	m.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GREEN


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


# Scatola con spigoli arrotondati (raggio r), normali lisce: niente piu' "Minecraft".
# uv in metri (va bene per le texture ripetute), seg = suddivisioni di ogni spigolo.
static func rbox(sx: float, sy: float, sz: float, r: float, seg: int = 4) -> ArrayMesh:
	r = minf(r, minf(sx, minf(sy, sz)) * 0.5 - 0.0001)
	r = maxf(r, 0.0005)
	var k := "rbox%.4f_%.4f_%.4f_%.4f_%d" % [sx, sy, sz, r, seg]
	if _mesh.has(k):
		return _mesh[k]
	var h := Vector3(sx, sy, sz) * 0.5 - Vector3(r, r, r)
	# coordinate lungo un asse: spigolo (tan per avere angoli uguali), interno, spigolo
	var cs := PackedFloat32Array()
	for i in seg + 1:
		cs.append(-1.0 - tan(deg_to_rad(45.0) * float(seg - i) / float(seg)))
	for i in range(1, seg + 1):
		cs.append(1.0 + tan(deg_to_rad(45.0) * float(i) / float(seg)))
	# cs: valori < -1 o > 1 = nella curva; -1 e 1 = fine della parte piatta
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var faces := [[Vector3.RIGHT, Vector3.BACK, Vector3.UP], [Vector3.LEFT, Vector3.FORWARD, Vector3.UP],
		[Vector3.UP, Vector3.RIGHT, Vector3.BACK], [Vector3.DOWN, Vector3.RIGHT, Vector3.FORWARD],
		[Vector3.BACK, Vector3.LEFT, Vector3.UP], [Vector3.FORWARD, Vector3.RIGHT, Vector3.UP]]
	var n := cs.size()
	for f in faces:
		var fn: Vector3 = f[0]
		var fu: Vector3 = f[1]
		var fv: Vector3 = f[2]
		var grid := []
		for j in n:
			var row := []
			for i in n:
				row.append(_rb_point(fn, fu, fv, cs[i], cs[j], h, r))
			grid.append(row)
		for j in n - 1:
			for i in n - 1:
				var a: Array = grid[j][i]
				var b: Array = grid[j][i + 1]
				var c: Array = grid[j + 1][i + 1]
				var d: Array = grid[j + 1][i]
				for v in [a, b, c, a, c, d]:
					var vv: Array = v
					st.set_normal(vv[1])
					st.set_uv(vv[2])
					st.add_vertex(vv[0])
	st.generate_tangents()
	var m := st.commit()
	_mesh[k] = m
	return m


static func _rb_point(fn: Vector3, fu: Vector3, fv: Vector3, cu: float, cv: float, h: Vector3, r: float) -> Array:
	# punto sul cubo "allargato": centro della faccia + spostamenti
	var hu := absf(fu.dot(h))
	var hv := absf(fv.dot(h))
	var hn := absf(fn.dot(h))
	var pu := _rb_c(cu, hu, r)
	var pv := _rb_c(cv, hv, r)
	var p := fn * (hn + r) + fu * pu + fv * pv
	var core := Vector3(clampf(p.x, -h.x, h.x), clampf(p.y, -h.y, h.y), clampf(p.z, -h.z, h.z))
	var d := p - core
	var nn := d.normalized() if d.length() > 0.000001 else fn
	var pos := core + nn * r
	var uv := Vector2(pos.dot(fu), -pos.dot(fv))
	return [pos, nn, uv]


static func _rb_c(c: float, hh: float, r: float) -> float:
	if c < -1.0:
		return -hh + (c + 1.0) * r
	if c > 1.0:
		return hh + (c - 1.0) * r
	return hh * c


# Superficie "a sezioni": sections = Array di PackedVector3Array, tutte con lo stesso numero di punti
# (anelli chiusi se closed). Normali lisce. cap = chiude il primo e l'ultimo anello.
static func loft(key: String, sections: Array, closed: bool = true, cap: bool = true, uv_m: float = 1.0, flip: bool = false, smooth: bool = true) -> ArrayMesh:
	if key != "" and _mesh.has(key):
		return _mesh[key]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var ns := sections.size()
	var np: int = (sections[0] as PackedVector3Array).size()
	var segs := np if closed else np - 1
	var vlen := 0.0
	var vlens := [0.0]
	for s in range(1, ns):
		vlen += ((sections[s] as PackedVector3Array)[0]).distance_to((sections[s - 1] as PackedVector3Array)[0])
		vlens.append(vlen)
	var ulens := []
	var u := 0.0
	var ring0: PackedVector3Array = sections[ns / 2]
	ulens.append(0.0)
	for i in segs:
		u += ring0[i].distance_to(ring0[(i + 1) % np])
		ulens.append(u)
	for s in ns - 1:
		var A: PackedVector3Array = sections[s]
		var B: PackedVector3Array = sections[s + 1]
		if flip:
			A = sections[s + 1]
			B = sections[s]
		for i in segs:
			var i2 := (i + 1) % np
			var uv00 := Vector2(ulens[i] / uv_m, vlens[s] / uv_m)
			var uv10 := Vector2(ulens[i + 1] / uv_m, vlens[s] / uv_m)
			var uv01 := Vector2(ulens[i] / uv_m, vlens[s + 1] / uv_m)
			var uv11 := Vector2(ulens[i + 1] / uv_m, vlens[s + 1] / uv_m)
			st.set_uv(uv00); st.add_vertex(A[i])
			st.set_uv(uv11); st.add_vertex(B[i2])
			st.set_uv(uv10); st.add_vertex(A[i2])
			st.set_uv(uv00); st.add_vertex(A[i])
			st.set_uv(uv01); st.add_vertex(B[i])
			st.set_uv(uv11); st.add_vertex(B[i2])
	if smooth:
		st.index()
	st.generate_normals()
	if cap and closed:
		# tappi separati (spigolo netto)
		var st2 := SurfaceTool.new()
		st2.begin(Mesh.PRIMITIVE_TRIANGLES)
		for e in [0, ns - 1]:
			var R: PackedVector3Array = sections[e]
			var c := Vector3.ZERO
			for p in R:
				c += p
			c /= float(np)
			for i in np:
				var i2 := (i + 1) % np
				if e == 0:
					st2.set_uv(Vector2(R[i].x, R[i].y) / uv_m); st2.add_vertex(R[i])
					st2.set_uv(Vector2(R[i2].x, R[i2].y) / uv_m); st2.add_vertex(R[i2])
					st2.set_uv(Vector2(c.x, c.y) / uv_m); st2.add_vertex(c)
				else:
					st2.set_uv(Vector2(R[i2].x, R[i2].y) / uv_m); st2.add_vertex(R[i2])
					st2.set_uv(Vector2(R[i].x, R[i].y) / uv_m); st2.add_vertex(R[i])
					st2.set_uv(Vector2(c.x, c.y) / uv_m); st2.add_vertex(c)
		st2.generate_normals()
		var arr := st.commit()
		st2.generate_tangents()
		st2.commit(arr)
		if key != "":
			_mesh[key] = arr
		return arr
	st.generate_tangents()
	var mesh := st.commit()
	if key != "":
		_mesh[key] = mesh
	return mesh


# Anello "rettangolo arrotondato" (superellisse) nel piano XY a quota z: w, h = semiassi, y0 = centro.
# e: esponente (2 = ellisse, 4-6 = quasi rettangolo), top_in: rientro in alto (fiancata che si stringe).
static func ring(n: int, w: float, h: float, y0: float, z: float, e: float = 4.0, top_in: float = 0.0, x0: float = 0.0) -> PackedVector3Array:
	var out := PackedVector3Array()
	for i in n:
		var a := TAU * float(i) / float(n)
		var ca := cos(a)
		var sa := sin(a)
		var x := signf(ca) * pow(absf(ca), 2.0 / e) * w
		var y := signf(sa) * pow(absf(sa), 2.0 / e) * h
		if y > 0.0:
			x *= 1.0 - top_in * (y / h)
		out.append(Vector3(x0 + x, y0 + y, z))
	return out


# Tubo lungo un percorso (Array di Vector3), raggio r. Per corde, maniglie, tubi, cornici.
static func tube(key: String, path: Array, r: float, sides: int = 10) -> ArrayMesh:
	if key != "" and _mesh.has(key):
		return _mesh[key]
	var secs := []
	var prev_n := Vector3.ZERO
	for i in path.size():
		var p: Vector3 = path[i]
		var tng: Vector3
		if i == 0:
			tng = (path[1] - path[0]).normalized()
		elif i == path.size() - 1:
			tng = (path[i] - path[i - 1]).normalized()
		else:
			tng = (path[i + 1] - path[i - 1]).normalized()
		var nrm := prev_n
		if nrm == Vector3.ZERO or absf(nrm.dot(tng)) > 0.99:
			nrm = Vector3.UP if absf(tng.dot(Vector3.UP)) < 0.9 else Vector3.RIGHT
		nrm = (nrm - tng * nrm.dot(tng)).normalized()
		prev_n = nrm
		var bin := tng.cross(nrm)
		var ring_p := PackedVector3Array()
		for k in sides:
			var a := TAU * float(k) / float(sides)
			ring_p.append(p + (nrm * cos(a) + bin * sin(a)) * r)
		secs.append(ring_p)
	return loft(key, secs, true, true, r * 6.0)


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
	# bus audio (volumi separati nelle Impostazioni): musiche, voci (stream messo dopo) ed effetti
	if file.begins_with("musica") or file in ["coro.ogg"]:
		p.bus = "Musica"
	elif file == "" or file.begins_with("voce"):
		p.bus = "Voci"
	else:
		p.bus = "Effetti"
	parent.add_child(p)
	return p


# Suona un effetto "usa e getta" (si elimina da solo a fine suono).
static var _ultimo_sfx := {}


static func sfx(parent: Node, file: String, db: float = 0.0, pitch: float = 1.0) -> void:
	# lo stesso effetto non riparte prima di 50 ms: un suono ripetuto a ogni fotogramma diventava un ronzio fisso
	var ora := Time.get_ticks_msec()
	if ora - int(_ultimo_sfx.get(file, -1000)) < 50:
		return
	_ultimo_sfx[file] = ora
	var st := audio(file)
	if st == null:
		return
	var p := AudioStreamPlayer.new()
	p.stream = st
	p.volume_db = db
	p.pitch_scale = pitch
	p.bus = "Voci" if file.get_slice("_", 0) in ["voce", "mamma", "lei", "capo", "zia", "giulia"] else "Effetti"
	parent.add_child(p)
	p.finished.connect(p.queue_free)
	p.play()
