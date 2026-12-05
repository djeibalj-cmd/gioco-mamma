extends RefCounted
# Automobile modellata col codice (non a blocchi): carrozzeria a sezioni con fiancate arrotondate,
# vetri, montanti, tetto, passaruota, cerchi, gomme, fari, paraurti, maniglie, specchietti, targa.
# Utilitaria a 5 porte, lunga 3.9 m. Il davanti e' verso -Z.
#   var a := Auto3D.build(parent, Color(0.7, 0.1, 0.1), {"targa": "AB 123 CD"})
#   a.get_meta("wheels") -> le 4 ruote (Node3D) da far girare con rotation.x
# opts: "targa" (testo), "frecce" (true: crea le frecce, meta "blinkers" = materiale),
#       "vetri" (false: niente vetri, per guardare da dentro), "interno" (false: niente sedili visibili), "scuola" (cartello SCUOLA GUIDA sul tetto)

const Forme := preload("res://forme.gd")

const L := 1.95          # mezza lunghezza
const W := 0.83          # mezza larghezza della carrozzeria
const BELT := 0.96       # linea di cintura (dove iniziano i vetri)
const ROOF := 1.5
const WR := 0.31         # raggio ruota
const AXLE_F := -1.25
const AXLE_R := 1.22
const WS0 := -0.78       # base del parabrezza
const WS1 := -0.08       # cima del parabrezza
const RW0 := 1.42        # cima del lunotto
const RW1 := 1.84        # base del lunotto


static func paint(col: Color) -> StandardMaterial3D:
	return Forme.mat("vernice_%s" % col.to_html(false), "", {"albedo_color": col, "metallic": 0.35, "roughness": 0.32,
		"clearcoat_enabled": true, "clearcoat": 1.0, "clearcoat_roughness": 0.06})


# profilo della parte bassa: (y basso, y alto, mezza larghezza) a quota z
static func _lower(z: float) -> Vector3:
	var yb := 0.27
	var yt := BELT
	if z < WS0:
		# cofano che scende verso il muso
		var u := clampf((WS0 - z) / (L + WS0), 0.0, 1.0)
		yt = lerpf(BELT, 0.74, pow(u, 0.8))
	elif z > 1.55:
		var u2 := clampf((z - 1.55) / (L - 1.55), 0.0, 1.0)
		yt = lerpf(BELT, 0.9, u2)
	var ends := 1.0
	var zz := absf(z)
	var lc := L - 0.32
	if zz > lc:
		var k := (zz - lc) / (L - lc)
		ends = sqrt(maxf(0.0, 1.0 - k * k))
	var w := W * (0.84 + 0.16 * ends)
	var hh := (yt - yb) * 0.5
	var yc := yb + hh
	hh *= 0.72 + 0.28 * ends
	return Vector3(yc, hh, w)


static func body_mesh(z_end: float = L) -> ArrayMesh:
	var key := "auto_scocca_%.2f" % z_end
	if z_end < L:
		var secs2 := []
		for i in 31:
			var z2 := lerpf(-L, z_end, (1.0 - cos(float(i) / 30.0 * PI * 0.5)))
			var p2 := _lower(z2)
			secs2.append(Forme.ring(40, p2.z, p2.y, p2.x, z2, 5.0, 0.06))
		return Forme.loft(key, secs2, true, true, 1.0)
	var secs := []
	var n := 40
	var steps := 44
	for i in steps + 1:
		var u := float(i) / float(steps)
		# piu' sezioni vicino alle estremita'
		var z := -L + (1.0 - cos(u * PI)) * 0.5 * 2.0 * L
		var p := _lower(z)
		secs.append(Forme.ring(n, p.z, p.y, p.x, z, 5.0, 0.06))
	return Forme.loft("auto_scocca", secs, true, true, 1.0)


static func glass_mesh() -> ArrayMesh:
	# abitacolo (vetri): dal parabrezza al lunotto, si stringe verso l'alto
	var secs := []
	var n := 32
	var steps := 30
	for i in steps + 1:
		var z := lerpf(WS0, RW1, float(i) / float(steps))
		var top := ROOF
		if z < WS1:
			top = lerpf(BELT + 0.01, ROOF, smoothstep(WS0, WS1, z))
		elif z > RW0:
			top = lerpf(ROOF, BELT + 0.04, smoothstep(RW0, RW1, z))
		var hh := maxf(0.004, (top - BELT + 0.02) * 0.5)
		secs.append(Forme.ring(n, W - 0.07, hh, BELT - 0.02 + hh, z, 6.0, 0.2))
	return Forme.loft("auto_vetri", secs, true, true, 1.0)


static func roof_mesh() -> ArrayMesh:
	var secs := []
	var n := 28
	var steps := 20
	var z0 := WS1 - 0.05
	var z1 := RW0 + 0.06
	for i in steps + 1:
		var u := float(i) / float(steps)
		var z := lerpf(z0, z1, u)
		var e := sin(u * PI)
		var w := (W - 0.07) * (1.0 - 0.2) * (0.9 + 0.1 * pow(e, 0.3))
		secs.append(Forme.ring(n, w, 0.035 * (0.4 + 0.6 * pow(e, 0.25)), ROOF + 0.005, z, 6.0, 0.0))
	return Forme.loft("auto_tetto", secs, true, true, 1.0)


static func tyre_mesh() -> ArrayMesh:
	var prof := Forme.pts([[0.19, -0.1], [0.27, -0.105], [0.3, -0.09], [WR, -0.05], [WR, 0.05], [0.3, 0.09], [0.27, 0.105], [0.19, 0.1]])
	return Forme.lathe("auto_gomma", prof, 36)


static func rim_mesh() -> ArrayMesh:
	var prof := Forme.pts([[0.0, -0.05], [0.2, -0.05], [0.205, 0.08], [0.2, 0.095], [0.17, 0.088], [0.1, 0.07], [0.06, 0.075], [0.0, 0.07]])
	return Forme.lathe("auto_cerchio", prof, 36)


# ------------------------------------------------------------ macchina vera (modello GLB dell'utente)
# assets/modelli/auto_*: fatta con Hyper3D, ridotta a ~150k triangoli (+ LOD). Il davanti del modello e' verso +Z:
# si gira di 180 gradi per avere il davanti verso -Z come le auto procedurali. La vernice (rossa nel modello)
# si ricolora con uno shader: solo i pixel "rossi vernice", il resto (vetri, gomme, fari) resta com'e'.
const MODELLO := "res://assets/modelli/auto_mesh.res"
const SCALA_VERA := Vector3(1.55, 1.7, 2.0)
static var _vera_mesh: Mesh = null
static var _vera_tex := {}
static var _vera_shader: Shader = null


static func vera_ok() -> bool:
	return ResourceLoader.exists(MODELLO)


static func _tex_vera(f: String) -> Texture2D:
	if _vera_tex.has(f):
		return _vera_tex[f]
	var t: Texture2D = null
	var path := "res://assets/modelli/" + f
	if FileAccess.file_exists(path):
		var img := Image.load_from_file(path)
		if img != null and not img.is_empty():
			img.generate_mipmaps()
			t = ImageTexture.create_from_image(img)
	if t == null and ResourceLoader.exists(path):
		t = load(path)
	_vera_tex[f] = t
	return t


static func _mat_vera(col: Color) -> ShaderMaterial:
	if _vera_shader == null:
		_vera_shader = Shader.new()
		_vera_shader.code = """
shader_type spatial;
uniform sampler2D ta : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D tn : hint_normal, filter_linear_mipmap_anisotropic;
uniform sampler2D tm : filter_linear_mipmap_anisotropic;
uniform vec3 vernice : source_color = vec3(0.8, 0.05, 0.05);
uniform float ricolora = 1.0;
void fragment() {
	vec3 c = texture(ta, UV).rgb;
	float mx = max(c.g, c.b);
	// quanto e' "vernice rossa": rosso netto, poco verde e blu
	float k = smoothstep(0.12, 0.3, c.r - mx) * ricolora;
	float lum = c.r * 1.25;
	vec3 nuovo = vernice * lum * 1.15;
	ALBEDO = mix(c, nuovo, k);
	vec4 mr = texture(tm, UV);
	METALLIC = mix(mr.b, 0.55, k);
	ROUGHNESS = mix(mr.g, 0.28, k);
	CLEARCOAT = k;
	CLEARCOAT_ROUGHNESS = 0.15;
	NORMAL_MAP = texture(tn, UV).rgb;
}
"""
	var m := ShaderMaterial.new()
	m.shader = _vera_shader
	m.set_shader_parameter("ta", _tex_vera("auto_a.jpg"))
	m.set_shader_parameter("tn", _tex_vera("auto_n.png"))
	m.set_shader_parameter("tm", _tex_vera("auto_mr.png"))
	# rosso (come il modello): niente ricolorazione
	var rosso := col.r > 0.45 and col.g < 0.2 and col.b < 0.2
	m.set_shader_parameter("vernice", col)
	m.set_shader_parameter("ricolora", 0.0 if rosso else 1.0)
	return m


static func build_vera(parent: Node, col: Color, opts: Dictionary = {}) -> Node3D:
	# auto del traffico / parcheggiata: modello vero. Se manca il file torna quella procedurale.
	if not vera_ok():
		return build(parent, col, opts)
	if _vera_mesh == null:
		_vera_mesh = load(MODELLO)
	var root := Node3D.new()
	parent.add_child(root)
	var mi := MeshInstance3D.new()
	mi.mesh = _vera_mesh
	mi.material_override = _mat_vera(col)
	mi.scale = SCALA_VERA
	mi.rotation.y = PI
	root.add_child(mi)
	root.set_meta("wheels", [])
	if opts.get("frecce", false):
		var bl := StandardMaterial3D.new()
		bl.albedo_color = Color(1.0, 0.55, 0.1)
		bl.emission_enabled = true
		bl.emission = Color(1.0, 0.55, 0.1)
		bl.emission_energy_multiplier = 0.0
		for sx in [-1.0, 1.0]:
			Forme.mi(root, Forme.rbox(0.12, 0.08, 0.06, 0.025), bl, Vector3(sx * 0.66, 0.66, -1.86), Vector3.ZERO, Vector3.ONE, false)
			Forme.mi(root, Forme.rbox(0.12, 0.08, 0.06, 0.025), bl, Vector3(sx * 0.7, 0.72, 1.86), Vector3.ZERO, Vector3.ONE, false)
		root.set_meta("blinkers", bl)
	return root


static func build(parent: Node, col: Color, opts: Dictionary = {}) -> Node3D:
	var root := Node3D.new()
	parent.add_child(root)
	var body := paint(col)
	var glass := Forme.mat("auto_vetro", "", {"albedo_color": Color(0.06, 0.08, 0.1), "metallic": 0.8, "roughness": 0.04,
		"clearcoat_enabled": true, "clearcoat": 1.0})
	var black := Forme.mat("auto_nero_opaco", "plastica_auto", {"albedo_color": Color(0.11, 0.11, 0.12), "uv1_triplanar": true, "uv1_scale": Vector3(3, 3, 3)})
	var trim := Forme.mat("auto_nero_lucido", "", {"albedo_color": Color(0.03, 0.03, 0.035), "roughness": 0.2, "metallic": 0.2})
	var chrome := Forme.mat("cromo", "", {"albedo_color": Color(0.85, 0.85, 0.87), "metallic": 1.0, "roughness": 0.18})
	var rubber := Forme.mat("auto_gomma", "gomma", {"albedo_color": Color(0.16, 0.16, 0.17), "uv1_scale": Vector3(1, 1, 1)})
	var alloy := Forme.mat("auto_cerchio", "", {"albedo_color": Color(0.72, 0.73, 0.75), "metallic": 0.9, "roughness": 0.28})
	var head := Forme.mat("auto_faro", "", {"albedo_color": Color(0.9, 0.92, 0.95), "metallic": 0.6, "roughness": 0.05,
		"emission_enabled": true, "emission": Color(1, 0.97, 0.88), "emission_energy_multiplier": 0.12, "clearcoat_enabled": true})
	var tail := Forme.mat("auto_fanale", "", {"albedo_color": Color(0.55, 0.02, 0.02), "roughness": 0.1, "metallic": 0.2,
		"emission_enabled": true, "emission": Color(1, 0.08, 0.05), "emission_energy_multiplier": 0.35, "clearcoat_enabled": true})
	var plate := Forme.mat("auto_targa", "", {"albedo_color": Color(0.95, 0.95, 0.93), "roughness": 0.4})
	var euro := Forme.mat("auto_targa_blu", "", {"albedo_color": Color(0.05, 0.2, 0.65), "roughness": 0.4})
	Forme.mi(root, body_mesh(opts.get("taglio", L)), body)
	if opts.get("vetri", true):
		Forme.mi(root, glass_mesh(), glass)
	Forme.mi(root, roof_mesh(), body)
	# montanti: A (lungo il parabrezza), B (nero), C (colore carrozzeria)
	for sx in [-1.0, 1.0]:
		var a_path := []
		for k in 7:
			var u := float(k) / 6.0
			var z := lerpf(WS0 + 0.02, WS1 - 0.02, u)
			var y := lerpf(BELT + 0.01, ROOF - 0.01, smoothstep(0.0, 1.0, u))
			var x: float = sx * lerpf(W - 0.08, (W - 0.07) * 0.82, u)
			a_path.append(Vector3(x, y, z))
		var pil_m: Material = body
		if opts.has("montanti"):
			pil_m = Forme.mat("montante_interno", "plastica_auto", {"albedo_color": opts["montanti"], "uv1_triplanar": true, "uv1_scale": Vector3(4, 4, 4)})
		Forme.mi(root, Forme.tube("auto_montante_a_%d" % int(sx), a_path, 0.035, 8), pil_m)
		var c_path := []
		for k in 7:
			var u := float(k) / 6.0
			var z := lerpf(RW1 - 0.03, RW0 - 0.04, u)
			var y := lerpf(BELT + 0.04, ROOF - 0.01, smoothstep(0.0, 1.0, u))
			var x: float = sx * lerpf(W - 0.13, (W - 0.07) * 0.8, u)
			c_path.append(Vector3(x, y, z))
		Forme.mi(root, Forme.tube("auto_montante_c_%d" % int(sx), c_path, 0.045, 8), body)
		# montante B e cornice nera dei finestrini
		Forme.mi(root, Forme.rbox(0.03, ROOF - BELT - 0.04, 0.1, 0.012), trim, Vector3(sx * (W - 0.1), (BELT + ROOF) * 0.5, 0.42), Vector3(0, 0, sx * 6.0))
		# passaruota (scuri) e ruote
		for az in [AXLE_F, AXLE_R]:
			Forme.mi(root, Forme.cyl(WR + 0.07, WR + 0.07, 0.02, 28), black, Vector3(sx * (W + 0.012), WR + 0.02, az), Vector3(0, 0, 90))
		# linee delle porte
		for dz in [-0.68, 0.42, 1.36]:
			Forme.mi(root, Forme.box(0.006, 0.62, 0.006), trim, Vector3(sx * (W + 0.002), 0.62, dz), Vector3.ZERO, Vector3.ONE, false)
		# maniglie
		for hz in [0.25, 1.15]:
			Forme.mi(root, Forme.rbox(0.03, 0.035, 0.16, 0.012), trim if col.v < 0.3 else body, Vector3(sx * (W + 0.005), 0.88, hz))
		# specchietto
		var mir := Node3D.new()
		mir.position = Vector3(sx * (W + 0.06), BELT + 0.06, WS0 + 0.12)
		root.add_child(mir)
		Forme.mi(mir, Forme.rbox(0.16, 0.1, 0.07, 0.03), body)
		Forme.mi(mir, Forme.box(0.12, 0.07, 0.005), chrome, Vector3(0, 0, 0.036), Vector3.ZERO, Vector3.ONE, false)
		Forme.mi(mir, Forme.rbox(0.08, 0.03, 0.03, 0.01), trim, Vector3(-sx * 0.08, -0.02, 0))
		# modanatura nera lungo la linea di cintura
		var belt := []
		for k in 9:
			var z := lerpf(WS0 + 0.03, RW1 - 0.05, float(k) / 8.0)
			belt.append(Vector3(sx * (W - 0.065), BELT + 0.005, z))
		Forme.mi(root, Forme.tube("auto_cintura_%d" % int(sx), belt, 0.014, 6), trim)
		# minigonna nera
		Forme.mi(root, Forme.rbox(0.05, 0.08, 1.7, 0.02), black, Vector3(sx * (W - 0.03), 0.3, 0.0))
	var wheels: Array = []
	for az in [AXLE_F, AXLE_R]:
		for sx in [-1.0, 1.0]:
			var wpiv := Node3D.new()
			wpiv.position = Vector3(sx * (W - 0.06), WR, az)
			root.add_child(wpiv)
			var wh := Node3D.new()
			wpiv.add_child(wh)
			var side := Node3D.new()
			side.rotation_degrees = Vector3(0, 0, -90.0 * sx)
			wh.add_child(side)
			Forme.mi(side, tyre_mesh(), rubber)
			Forme.mi(side, rim_mesh(), alloy)
			for k in 5:
				var a := TAU * float(k) / 5.0
				Forme.mi(side, Forme.rbox(0.035, 0.02, 0.15, 0.008), alloy, Vector3(cos(a) * 0.11, 0.08, sin(a) * 0.11), Vector3(0, -rad_to_deg(a) + 90.0, 0))
			Forme.mi(side, Forme.cyl(0.035, 0.04, 0.02, 16), chrome, Vector3(0, 0.09, 0))
			wheels.append(wh)
	root.set_meta("wheels", wheels)
	# muso: paraurti, griglia, fari
	Forme.mi(root, Forme.rbox(1.68, 0.24, 0.2, 0.09, 5), black, Vector3(0, 0.38, -L + 0.06))
	Forme.mi(root, Forme.rbox(0.9, 0.12, 0.06, 0.04), trim, Vector3(0, 0.62, -L + 0.06))
	for k in 4:
		Forme.mi(root, Forme.box(0.84, 0.008, 0.02), chrome, Vector3(0, 0.58 + float(k) * 0.025, -L + 0.03), Vector3.ZERO, Vector3.ONE, false)
	for sx in [-1.0, 1.0]:
		var hl := Forme.mi(root, Forme.rbox(0.36, 0.13, 0.12, 0.05), head, Vector3(sx * 0.58, 0.7, -L + 0.12), Vector3(0, sx * -12.0, 0))
		hl.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		Forme.mi(root, Forme.cyl(0.05, 0.05, 0.02, 16), chrome, Vector3(sx * 0.66, 0.7, -L + 0.06), Vector3(90, 0, 0), Vector3.ONE, false)
		Forme.mi(root, Forme.rbox(0.18, 0.05, 0.04, 0.02), head, Vector3(sx * 0.6, 0.38, -L - 0.03), Vector3.ZERO, Vector3.ONE, false)
	# coda: paraurti, fanali, targa
	Forme.mi(root, Forme.rbox(1.66, 0.26, 0.2, 0.09, 5), black, Vector3(0, 0.4, L - 0.07))
	for sx in [-1.0, 1.0]:
		Forme.mi(root, Forme.rbox(0.12, 0.34, 0.1, 0.04), tail, Vector3(sx * 0.72, 0.85, L - 0.1), Vector3.ZERO, Vector3.ONE, false)
	var plate_txt: String = opts.get("targa", "")
	if plate_txt != "":
		for zs in [-1.0, 1.0]:
			var pz: float = (L + 0.05) * zs
			Forme.mi(root, Forme.rbox(0.52, 0.12, 0.01, 0.004), plate, Vector3(0, 0.45, pz), Vector3.ZERO, Vector3.ONE, false)
			Forme.mi(root, Forme.box(0.05, 0.12, 0.012), euro, Vector3(-0.24 * zs, 0.45, pz), Vector3.ZERO, Vector3.ONE, false)
			var l := Label3D.new()
			Forme.put(l, {"text": plate_txt, "font_size": 48, "pixel_size": 0.0018, "modulate": Color(0.05, 0.05, 0.08), "outline_size": 0, "shaded": true, "double_sided": false})
			l.position = Vector3(0.02 * zs, 0.448, pz + 0.008 * zs)
			if zs < 0.0:
				l.rotation_degrees = Vector3(0, 180, 0)
			root.add_child(l)
	if opts.get("frecce", false):
		var bl := StandardMaterial3D.new()
		bl.albedo_color = Color(1.0, 0.55, 0.1)
		bl.emission_enabled = true
		bl.emission = Color(1.0, 0.55, 0.1)
		bl.emission_energy_multiplier = 0.0
		for sx in [-1.0, 1.0]:
			Forme.mi(root, Forme.rbox(0.1, 0.07, 0.06, 0.025), bl, Vector3(sx * 0.73, 0.62, L - 0.08), Vector3.ZERO, Vector3.ONE, false)
			Forme.mi(root, Forme.rbox(0.1, 0.06, 0.06, 0.025), bl, Vector3(sx * 0.7, 0.58, -L + 0.1), Vector3.ZERO, Vector3.ONE, false)
		root.set_meta("blinkers", bl)
	if opts.get("interno", true):
		var seat := Forme.mat("sedile_auto", "tessuto_sedile", {"albedo_color": Color(0.35, 0.36, 0.4)})
		for sx in [-0.38, 0.38]:
			Forme.mi(root, Forme.rbox(0.48, 0.5, 0.12, 0.06), seat, Vector3(sx, 1.1, 0.32), Vector3(-12, 0, 0))
			Forme.mi(root, Forme.rbox(0.28, 0.16, 0.1, 0.05), seat, Vector3(sx, 1.42, 0.37), Vector3(-8, 0, 0))
	if opts.get("scuola", false):
		var sign_m := Forme.mat("cartello_scuola_guida", "", {"albedo_color": Color(0.1, 0.25, 0.75), "roughness": 0.3})
		Forme.mi(root, Forme.rbox(0.7, 0.2, 0.1, 0.03), sign_m, Vector3(0, ROOF + 0.14, 0.6))
		for zs in [-1.0, 1.0]:
			var l2 := Label3D.new()
			Forme.put(l2, {"text": "SCUOLA GUIDA", "font_size": 40, "pixel_size": 0.0028, "modulate": Color.WHITE, "outline_size": 0, "shaded": true, "double_sided": false})
			l2.position = Vector3(0, ROOF + 0.14, 0.6 + 0.052 * zs)
			if zs < 0.0:
				l2.rotation_degrees = Vector3(0, 180, 0)
			root.add_child(l2)
	return root
