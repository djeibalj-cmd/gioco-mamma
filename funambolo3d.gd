extends "res://livello_base.gd"
# LIVELLO 6: IL FUNAMBOLO (prima persona, come il livello 1)
# Cammini su un cavo d'acciaio teso tra due montagne, con l'asta in mano.
# Sotto: 800 metri di vuoto e un mare di nuvole. Sopra: la mamma al telefono.
#   A / D (o frecce): sposti il peso      I / O / P: rispondi alla mamma
# Vento, aquile e urla della mamma ti sbilanciano. Oltre MAX_LEAN cadi.

const WIRE_LEN := 72.0         # metri di cavo
const SAG := 2.6               # quanto e' "pancia" il cavo a meta'
const EYE_H := 1.68
const CAM_PITCH := -13.0
const MAX_LEAN := 0.56         # radianti (~32 gradi): oltre si cade
const CTRL := 3.3              # quanto conta A / D
const DAMP := 1.0

const SIGNS := [
	[9.0, "SE LEGGI QUESTO\nSEI ANCORA VIVO"],
	[19.0, "ASSICURAZIONE\nNON VALIDA\nOLTRE QUESTO PUNTO"],
	[29.0, "QUI E' CADUTO MARIO\nCIAO MARIO"],
	[37.0, "META' STRADA\nTORNARE INDIETRO\nE' DA BOOMER"],
	[47.0, "SORRIDI\nSEI IN DIRETTA"],
	[57.0, "ULTIMI 15 METRI\nNON MOLLARE\n(LA RATA DEL MUTUO)"],
	[66.0, "QUASI ARRIVATO\nO QUASI MORTO\nDIPENDE DA TE"],
]

var mounts: Array = []
var wire_a := Vector3.ZERO
var wire_b := Vector3.ZERO
var wire_segs: Array[MeshInstance3D] = []
var walker: Node3D
var cam: Camera3D
var rig: Node3D                # asta e mani, figlio della camera
var signs: Array[Node3D] = []

var prog := 0.0                # 0..1 lungo il cavo
var lean := 0.0                # + = sbilanciato a destra
var lean_v := 0.0
var drift := FastNoiseLite.new()
var shake := 0.0
var gust_t := 5.0
var gust_warn := 0.0
var gust_on := 0.0
var gust_dir := 1.0
var gust_pow := 1.0
var eagle: Node3D
var eagle_wings: Array[Node3D] = []
var eagle_on := false
var eagle_dir := 1.0
var eagle_hit := false
var eagle_t := 10.0
var streaks: Array[MeshInstance3D] = []
var streak_mat: StandardMaterial3D
var wind_alpha := 0.0
var wind_snd: AudioStreamPlayer
var fall_t := 0.0
var fall_v := Vector3.ZERO
var fall_spin := 0.0


func _init() -> void:
	level_num = 6
	level_name = "IL FUNAMBOLO"
	level_time = 60.0
	next_scene = "res://funerale3d.tscn"
	music_file = "musica_funambolo.ogg"
	music_db = -11.0
	intro_text = "Un cavo d'acciaio tra due montagne. Sotto: 800 metri di vuoto.\nE ovviamente... squilla il telefono.\n\nA / D  oppure  ← →    sposti il peso\nI / O / P    rispondi alla mamma\n\nOcchio al vento e alle aquile.\nArriva dall'altra parte in 60 secondi."
	win_text = "Sei arrivato dall'altra parte. Vivo.\nLa mamma: \"Bravo! Adesso torna indietro:\nhai dimenticato il giubbotto.\""
	ansia_lose_text = "La mamma ha chiamato i pompieri, l'elisoccorso\ne la zia Pina. Ora il cavo e' sotto sequestro."
	mom_questions = [
		{"q": "Hai le mutande pulite? Se cadi ti vedono all'obitorio!", "a": ["Nuove, col cartellino", "Le stesse di ieri", "Non le ho proprio"], "good": 0},
		{"q": "L'hai fatta l'assicurazione sulla vita?", "a": ["Sì, la beneficiaria sei tu", "No, morirò povero", "La paga la nonna"], "good": 0},
		{"q": "Se muori chi mi porta la spesa il sabato?", "a": ["Ho già pagato il rider fino al 2040", "Nessuno, arrangiati", "Il figlio del vicino"], "good": 0},
		{"q": "Il testamento l'hai fatto? La Play a chi va?", "a": ["Tutto a te, mamma", "Tutto al gatto", "Ho solo debiti"], "good": 0},
		{"q": "Hai mangiato prima di salire? A stomaco vuoto si cade!", "a": ["Lasagna doppia, mamma", "Un caffè", "Mangio dopo, se ci arrivo"], "good": 0},
		{"q": "Perché non fai un lavoro normale come tuo cugino notaio?", "a": ["Questo fa curriculum, mamma", "Mi pagano in visibilità", "Il cugino è un fallito"], "good": 0},
		{"q": "Mandami la posizione, così so dove venire a raccoglierti.", "a": ["Te la mando in tempo reale", "Cerca 'burrone' sulla mappa", "All'aldilà non c'è campo"], "good": 0},
		{"q": "Il figlio della Gina è caduto da una sedia e si è rotto tutto!", "a": ["Io sto attentissimo, mamma", "Almeno lui era su una sedia", "La sedia era più alta?"], "good": 0},
		{"q": "Hai una voce strana. Sembri a 800 metri d'altezza.", "a": ["Sono in galleria, mamma", "Sono a 800 metri d'altezza", "È la tua linea che fa schifo"], "good": 0},
		{"q": "Se cadi non vengo al funerale, ho i capelli da fare.", "a": ["Ti prenoto io la parrucchiera", "Vieni in tuta, chi se ne frega", "Fai una diretta, allora"], "good": 0},
		{"q": "Ti sei messo la crema? Lassù il sole picchia!", "a": ["Protezione 50, mamma", "Mi abbronzo cadendo", "Che crema?"], "good": 0},
	]


# ------------------------------------------------------------ scena

func _build_level() -> void:
	_build_sky()
	_build_landscape()
	_build_clouds()
	_build_wire()
	_build_signs()
	_build_player()
	_build_eagle()
	_build_streaks()
	drift.seed = rng.randi()
	drift.frequency = 0.35


func _build_sky() -> void:
	var env := make_env({
		"ambient_light_energy": 0.55, "glow_intensity": 0.9, "glow_strength": 1.1, "glow_bloom": 0.12, "glow_hdr_threshold": 0.9,
		"fog_enabled": true, "fog_light_color": Color(0.82, 0.52, 0.44), "fog_density": 0.0035,
		"fog_aerial_perspective": 0.6, "fog_sun_scatter": 0.4, "fog_sky_affect": 0.0, "adjustment_saturation": 1.1,
	}, {
		"sky_top_color": Color(0.16, 0.2, 0.42), "sky_horizon_color": Color(1.0, 0.55, 0.32), "sky_curve": 0.12,
		"ground_bottom_color": Color(0.12, 0.08, 0.1), "ground_horizon_color": Color(0.85, 0.45, 0.3), "ground_curve": 0.05,
		"sun_angle_max": 25.0, "sun_curve": 0.08, "use_debanding": true,
	})
	env.ssil_enabled = false
	# sole basso davanti (controluce dorato) + luce fredda alle spalle per leggere asta e mani
	var sun := DirectionalLight3D.new()
	sun.transform.basis = Basis.looking_at(Vector3(0.25, -0.16, 1.0).normalized(), Vector3.UP)
	Forme.put(sun, {"light_color": Color(1.0, 0.62, 0.38), "light_energy": 1.7, "shadow_enabled": true,
		"directional_shadow_max_distance": 60.0, "light_angular_distance": 1.0})
	add_child(sun)
	var fill := DirectionalLight3D.new()
	fill.transform.basis = Basis.looking_at(Vector3(-0.35, -0.45, -1.0).normalized(), Vector3.UP)
	Forme.put(fill, {"light_color": Color(0.5, 0.58, 0.95), "light_energy": 0.55, "shadow_enabled": false, "sky_mode": DirectionalLight3D.SKY_MODE_LIGHT_ONLY})
	add_child(fill)


func _height(m: Array, x: float, z: float) -> float:
	var radius: float = m[1]
	var hgt: float = m[2]
	var plateau: float = m[3]
	var nz: FastNoiseLite = m[4]
	var c: Vector3 = m[0]
	var d := Vector2(x, z).length() / radius
	var f := pow(clampf(1.0 - d, 0.0, 1.0), 1.35)
	var n := nz.get_noise_2d(x + c.x, z + c.z)
	return minf(hgt * f + n * hgt * 0.2 * (0.25 + f), plateau)


func _mountain(c: Vector3, radius: float, hgt: float, plateau: float, seed_v: int, res: int, mat: Material) -> Array:
	var nz := FastNoiseLite.new()
	nz.seed = seed_v
	nz.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	nz.frequency = 1.4 / radius
	nz.fractal_type = FastNoiseLite.FRACTAL_RIDGED
	nz.fractal_octaves = 5
	var m: Array = [c, radius, hgt, plateau, nz]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in res + 1:
		for i in res + 1:
			var x := -radius + 2.0 * radius * float(i) / float(res)
			var z := -radius + 2.0 * radius * float(j) / float(res)
			st.set_uv(Vector2(x, z) * 0.2)
			st.add_vertex(Vector3(x, _height(m, x, z), z))
	for j in res:
		for i in res:
			var i00 := j * (res + 1) + i
			st.add_index(i00)
			st.add_index(i00 + 1)
			st.add_index(i00 + res + 1)
			st.add_index(i00 + 1)
			st.add_index(i00 + res + 2)
			st.add_index(i00 + res + 1)
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = mat
	mi.position = c
	add_child(mi)
	mounts.append(m)
	return m


func _top_y(m: Array, lx: float, lz: float) -> float:
	var c: Vector3 = m[0]
	return c.y + _height(m, lx, lz)


func _build_landscape() -> void:
	var rock := Forme.mat("roccia", "roccia", {"uv1_triplanar": true, "uv1_scale": Vector3(0.16, 0.16, 0.16), "normal_scale": 1.4})
	var rock_far := Forme.mat("roccia_lontana", "roccia", {"uv1_triplanar": true, "uv1_scale": Vector3(0.05, 0.05, 0.05), "albedo_color": Color(0.75, 0.72, 0.8)})
	# le due vette del cavo: piccolo pianoro in cima, pareti ripide sotto
	var start := _mountain(Vector3(0.0, -56.0, 12.0), 30.0, 76.0, 56.0, 11, 150, rock)
	var end := _mountain(Vector3(1.0, -56.0, -WIRE_LEN - 12.0), 30.0, 76.0, 56.3, 23, 150, rock)
	wire_a = Vector3(0, _top_y(start, 0.0, -12.0) + 1.25, -0.5)
	wire_b = Vector3(0, _top_y(end, -1.0, 12.0) + 1.25, -WIRE_LEN + 0.5)
	# pareti della gola e catene lontane: tante vette che si sovrappongono
	var far := [
		[Vector3(-46, -70, -10), 34.0, 88.0], [Vector3(-58, -70, -48), 38.0, 104.0], [Vector3(-40, -70, -95), 30.0, 82.0],
		[Vector3(48, -70, -18), 34.0, 92.0], [Vector3(60, -70, -62), 40.0, 110.0], [Vector3(44, -70, -104), 30.0, 86.0],
		[Vector3(-20, -80, -190), 60.0, 120.0], [Vector3(60, -80, -210), 70.0, 132.0], [Vector3(-110, -80, -150), 60.0, 110.0],
		[Vector3(120, -80, -140), 60.0, 112.0], [Vector3(-130, -80, -40), 55.0, 96.0], [Vector3(140, -80, -50), 55.0, 100.0],
	]
	for i in far.size():
		var fm: Array = far[i]
		_mountain(fm[0], fm[1], fm[2], 999.0, 31 + i, 80, rock_far if i >= 6 else rock)
	# pali di partenza e arrivo
	var wood := Forme.mat("palo", "legno", {"uv1_triplanar": true, "uv1_scale": Vector3(2, 2, 2), "albedo_color": Color(0.6, 0.5, 0.45)})
	var steel := Forme.mat("cavo", "", {"albedo_color": Color(0.15, 0.15, 0.16), "metallic": 0.9, "roughness": 0.35})
	for p in [wire_a, wire_b]:
		var base: Vector3 = p - Vector3(0, 1.25, 0)
		for sx in [-0.5, 0.5]:
			Forme.mi(self, Forme.cyl(0.08, 0.1, 1.6), wood, base + Vector3(sx, 0.7, 0), Vector3(0, 0, -sx * 14.0))
		Forme.mi(self, Forme.box(1.3, 0.12, 0.14), wood, base + Vector3(0, 1.3, 0))
		Forme.mi(self, Forme.cyl(0.09, 0.09, 0.08), steel, base + Vector3(0, 1.25, 0), Vector3(90, 0, 0))
	# bandierina all'arrivo (traguardo) con cartello
	var flag := Forme.mat("bandiera_arrivo", "", {"albedo_color": Color(0.95, 0.2, 0.25), "cull_mode": BaseMaterial3D.CULL_DISABLED, "roughness": 0.8})
	var fb: Vector3 = wire_b - Vector3(1.4, 1.25, 1.0)
	Forme.mi(self, Forme.cyl(0.025, 0.03, 2.6), wood, fb + Vector3(0, 1.3, 0))
	Forme.mi(self, Forme.box(0.9, 0.55, 0.01), flag, fb + Vector3(0.47, 2.25, 0))
	var arr := _sign_label("ARRIVO\n(forse)", 64)
	arr.position = fb + Vector3(0.47, 2.25, 0.02)
	add_child(arr)


func _build_clouds() -> void:
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
uniform sampler2D n1 : repeat_enable, filter_linear_mipmap;
uniform sampler2D n2 : repeat_enable, filter_linear_mipmap;
uniform vec4 lit : source_color = vec4(1.0, 0.7, 0.5, 1.0);
uniform vec4 shade : source_color = vec4(0.36, 0.3, 0.45, 1.0);
uniform float cover = 0.3;
void fragment() {
	vec2 uv = UV * 9.0;
	float a = texture(n1, uv + TIME * vec2(0.003, 0.0015)).r;
	float b = texture(n2, uv * 2.7 - TIME * vec2(0.002, 0.004)).r;
	float d = a * 0.68 + b * 0.32;
	float edge = 1.0 - smoothstep(0.32, 0.5, length(UV - 0.5));
	ALBEDO = mix(shade.rgb, lit.rgb, smoothstep(0.35, 0.85, d)) * 1.12;
	ALPHA = smoothstep(cover, cover + 0.3, d) * edge * 0.98;
}
"""
	for layer in 3:
		var mat := ShaderMaterial.new()
		mat.shader = sh
		for k in 2:
			var nt := NoiseTexture2D.new()
			var fn := FastNoiseLite.new()
			fn.seed = 300 + k + layer * 7
			fn.frequency = 0.008 if k == 0 else 0.02
			fn.fractal_octaves = 5
			nt.noise = fn
			nt.seamless = true
			nt.width = 512
			nt.height = 512
			nt.generate_mipmaps = true
			mat.set_shader_parameter("n1" if k == 0 else "n2", nt)
		mat.set_shader_parameter("cover", [0.3, 0.26, 0.2][layer])
		var mi := MeshInstance3D.new()
		mi.mesh = Forme.plane(420.0, 420.0)
		mi.material_override = mat
		mi.position = Vector3(0, -38.0 - float(layer) * 6.0, -60.0)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)


# ------------------------------------------------------------ cavo

func _build_wire() -> void:
	var steel := Forme.mat("cavo", "", {"albedo_color": Color(0.15, 0.15, 0.16), "metallic": 0.9, "roughness": 0.35})
	var seg_mesh := Forme.cyl(0.016, 0.016, 1.0, 8)
	for i in 96:
		wire_segs.append(Forme.mi(self, seg_mesh, steel, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, false))
	_update_wire()


# y del cavo alla distanza s (metri dalla partenza), con il peso del funambolo che lo abbassa
func _wire_y(s: float) -> float:
	var u := clampf(s / WIRE_LEN, 0.0, 1.0)
	var y := lerpf(wire_a.y, wire_b.y, u) - SAG * 4.0 * u * (1.0 - u)
	var me := prog * WIRE_LEN
	var load := 0.0
	if s < me:
		load = s / maxf(me, 0.01)
	else:
		load = (WIRE_LEN - s) / maxf(WIRE_LEN - me, 0.01)
	var dip := 0.35 * clampf(sin(PI * prog) * 1.4, 0.0, 1.0)
	return y - dip * clampf(load, 0.0, 1.0)


func _update_wire() -> void:
	var n := wire_segs.size()
	var prev := Vector3(0, _wire_y(0.0), wire_a.z)
	for i in n:
		var s := WIRE_LEN * float(i + 1) / float(n)
		var p := Vector3(0, _wire_y(s), lerpf(wire_a.z, wire_b.z, s / WIRE_LEN))
		var d := p - prev
		var y := d.normalized()
		var z := Vector3.RIGHT.cross(y)
		wire_segs[i].transform = Transform3D(Basis(Vector3.RIGHT, y * d.length(), z), (p + prev) * 0.5)
		prev = p


func _sign_label(txt: String, fs: int) -> Label3D:
	var l := Label3D.new()
	Forme.put(l, {"text": txt, "font_size": fs, "pixel_size": 0.0028, "modulate": Color(0.12, 0.08, 0.06),
		"outline_size": 0, "shaded": true, "double_sided": false, "horizontal_alignment": HORIZONTAL_ALIGNMENT_CENTER,
		"line_spacing": -6.0})
	var f = load("res://assets/font/Poppins-Bold.ttf")
	if f != null:
		l.font = f
	return l


# cartelli appesi sotto il cavo: l'umorismo del percorso
func _build_signs() -> void:
	var wood := Forme.mat("cartello_legno", "lino", {"albedo_color": Color(0.98, 0.86, 0.45), "uv1_scale": Vector3(2, 2, 2)})
	var rim := Forme.mat("cartello_bordo", "legno", {"albedo_color": Color(0.55, 0.38, 0.24)})
	var rope := Forme.mat("corda", "", {"albedo_color": Color(0.55, 0.45, 0.3), "roughness": 0.9})
	for sg in SIGNS:
		var s: float = sg[0]
		var n := Node3D.new()
		add_child(n)
		n.position = Vector3(0, _wire_y(s), lerpf(wire_a.z, wire_b.z, s / WIRE_LEN))
		var plate := Node3D.new()
		n.add_child(plate)
		for sx in [-0.36, 0.36]:
			Forme.mi(plate, Forme.cyl(0.006, 0.006, 0.52, 6), rope, Vector3(sx * 0.6, -0.26, 0), Vector3(0, 0, sx * 40.0))
		Forme.mi(plate, Forme.box(1.12, 0.57, 0.03), rim, Vector3(0, -0.72, -0.01))
		Forme.mi(plate, Forme.box(1.04, 0.49, 0.035), wood, Vector3(0, -0.72, 0))
		var l := _sign_label(str(sg[1]), 44)
		l.position = Vector3(0, -0.72, 0.02)
		plate.add_child(l)
		if str(sg[1]).begins_with("QUI E' CADUTO"):
			# la corona di fiori e il lumino per Mario
			var wreath := TorusMesh.new()
			wreath.inner_radius = 0.12
			wreath.outer_radius = 0.2
			var leaves := Forme.mat("corona", "", {"albedo_color": Color(0.16, 0.35, 0.14), "roughness": 0.8})
			Forme.mi(plate, wreath, leaves, Vector3(0, -1.2, 0.03), Vector3(90, 0, 0))
			var flower := Forme.mat("fiori_corona", "", {"albedo_color": Color(0.95, 0.95, 0.9), "roughness": 0.7})
			for k in 9:
				var a := TAU * float(k) / 9.0
				Forme.mi(plate, Forme.sphere(0.035, 8), flower, Vector3(cos(a) * 0.16, -1.2 + sin(a) * 0.16, 0.06))
			var candle := Forme.mat("lumino", "", {"albedo_color": Color(0.85, 0.1, 0.1), "roughness": 0.3})
			Forme.mi(plate, Forme.cyl(0.03, 0.03, 0.07), candle, Vector3(0.38, -1.0, 0.02))
			var flame := Forme.mat("fiamma", "", {"albedo_color": Color(1.0, 0.7, 0.3), "emission_enabled": true, "emission": Color(1.0, 0.55, 0.2), "emission_energy_multiplier": 4.0, "shading_mode": BaseMaterial3D.SHADING_MODE_UNSHADED})
			Forme.mi(plate, Forme.sphere(0.016, 8), flame, Vector3(0.38, -0.95, 0.02), Vector3.ZERO, Vector3(1, 1.8, 1), false)
		signs.append(plate)


# ------------------------------------------------------------ giocatore: camera, asta, mani

func _build_player() -> void:
	walker = Node3D.new()
	add_child(walker)
	cam = make_camera(70.0, 900.0)
	cam.position = Vector3(0, EYE_H, 0)
	walker.add_child(cam)
	if QUALITY >= 1:
		var attr := CameraAttributesPractical.new()
		Forme.put(attr, {"dof_blur_far_enabled": true, "dof_blur_far_distance": 140.0, "dof_blur_far_transition": 200.0, "dof_blur_amount": 0.04})
		cam.attributes = attr
	rig = Node3D.new()
	cam.add_child(rig)
	var fleece := Forme.mat("pile_funambolo", "pile", {"albedo_color": Color(0.95, 0.42, 0.18), "uv1_scale": Vector3(3, 3, 3)})
	var pole := Forme.mat("asta", "legno", {"uv1_triplanar": true, "uv1_scale": Vector3(4, 4, 4), "albedo_color": Color(0.85, 0.72, 0.55), "roughness": 0.45, "clearcoat_enabled": true, "clearcoat": 0.6})
	var glove := Forme.mat("guanto", "pelle", {"albedo_color": Color(0.22, 0.23, 0.26), "roughness": 0.55, "uv1_scale": Vector3(4, 4, 4)})
	var glove_f := Forme.mat("guanto_dita", "pelle", {"albedo_color": Color(0.75, 0.16, 0.14), "roughness": 0.55, "uv1_scale": Vector3(4, 4, 4)})
	var rib_m := Forme.mat("polsino_pile", "pile", {"albedo_color": Color(0.7, 0.28, 0.1), "uv1_scale": Vector3(6, 6, 6)})
	var tape := Forme.mat("nastro_asta", "", {"albedo_color": Color(0.9, 0.15, 0.15), "roughness": 0.6})
	# l'asta: lunga 4.4 m, attraversa lo schermo
	Forme.mi(rig, Forme.cyl(0.017, 0.017, 4.4, 16), pole, Vector3.ZERO, Vector3(0, 0, 90))
	for sx in [-1.0, 1.0]:
		for k in 3:
			Forme.mi(rig, Forme.cyl(0.0185, 0.0185, 0.035, 16), tape, Vector3(sx * (0.62 + 0.12 * k), 0, 0), Vector3(0, 0, 90))
		# pugno guantato chiuso sull'asta (guanti da arrampicata: grigio scuro con le dita rosse)
		var h := Node3D.new()
		h.position = Vector3(sx * 0.27, 0, 0)
		rig.add_child(h)
		# dorso della mano: sopra e un po' verso di te
		Forme.mi(h, Forme.sphere(1.0, 20), glove, Vector3(0, 0.022, 0.026), Vector3(-30, 0, 0), Vector3(0.05, 0.026, 0.05))
		# quattro dita avvolte (le nocche si vedono sopra, le punte spariscono dietro l'asta)
		for f in 4:
			var fx: float = (float(f) - 1.5) * 0.021
			var ring := TorusMesh.new()
			ring.inner_radius = 0.0175
			ring.outer_radius = 0.032
			ring.rings = 24
			Forme.mi(h, ring, glove_f, Vector3(fx, 0.0, 0.0), Vector3(0, 0, 90), Vector3(1.0, 0.45, 1.0))
			Forme.mi(h, Forme.sphere(0.0115, 10), glove, Vector3(fx, 0.03, 0.004))
		# pollice che chiude sotto, verso di te
		Forme.mi(h, Forme.capsule(0.013, 0.07), glove, Vector3(-sx * 0.035, -0.01, 0.034), Vector3(-75, 0, sx * 55.0))
		# polsino del guanto e manica del pile che sale verso il basso dello schermo
		var wrist := Vector3(sx * 0.27, 0.01, 0.065)
		var elbow := Vector3(sx * 0.36, -0.36, 0.3)
		var cuff := Forme.mi(rig, Forme.cyl(0.04, 0.042, 1.0, 18), glove)
		_segment(cuff, wrist, wrist.lerp(elbow, 0.12))
		var sleeve := Forme.mi(rig, Forme.cyl(0.05, 0.064, 1.0, 20), fleece)
		_segment(sleeve, wrist.lerp(elbow, 0.1), elbow)
		var rib := Forme.mi(rig, Forme.cyl(0.052, 0.052, 1.0, 20), rib_m)
		_segment(rib, wrist.lerp(elbow, 0.09), wrist.lerp(elbow, 0.16))
	rig.position = Vector3(0, -0.29, -0.6)
	var key := OmniLight3D.new()
	key.position = Vector3(0.2, 0.3, 0.2)
	Forme.put(key, {"light_color": Color(1.0, 0.75, 0.55), "light_energy": 0.6, "omni_range": 1.6, "shadow_enabled": false})
	cam.add_child(key)


func _segment(m: MeshInstance3D, a: Vector3, b: Vector3) -> void:
	var d := b - a
	var y := d.normalized()
	var x := y.cross(Vector3.FORWARD).normalized()
	if x.length() < 0.1:
		x = Vector3.RIGHT
	var z := x.cross(y)
	m.transform = Transform3D(Basis(x, y * d.length(), z), (a + b) * 0.5)


# ------------------------------------------------------------ aquila

func _build_eagle() -> void:
	eagle = Node3D.new()
	add_child(eagle)
	var brown := Forme.mat("aquila", "pile", {"albedo_color": Color(0.36, 0.22, 0.12), "uv1_scale": Vector3(4, 4, 4)})
	var white := Forme.mat("aquila_testa", "pile", {"albedo_color": Color(0.95, 0.93, 0.88)})
	var yellow := Forme.mat("aquila_becco", "", {"albedo_color": Color(1.0, 0.75, 0.1), "roughness": 0.4})
	var black := Forme.mat("aquila_occhio", "", {"albedo_color": Color(0.02, 0.02, 0.02), "roughness": 0.1})
	Forme.mi(eagle, Forme.capsule(0.22, 1.0), brown, Vector3.ZERO, Vector3(0, 0, 90))
	Forme.mi(eagle, Forme.sphere(0.2, 16), white, Vector3(0.52, 0.1, 0))
	Forme.mi(eagle, Forme.cyl(0.0, 0.07, 0.2, 8), yellow, Vector3(0.74, 0.06, 0), Vector3(0, 0, -100))
	for sz in [-1.0, 1.0]:
		Forme.mi(eagle, Forme.sphere(0.035, 8), black, Vector3(0.62, 0.16, sz * 0.12))
		var w := Node3D.new()
		w.position = Vector3(0.05, 0.08, sz * 0.15)
		eagle.add_child(w)
		Forme.mi(w, Forme.box(0.55, 0.05, 1.1), brown, Vector3(0, 0, sz * 0.55))
		Forme.mi(w, Forme.box(0.35, 0.04, 0.5), brown, Vector3(-0.12, 0, sz * 1.3), Vector3(0, sz * 12.0, 0))
		eagle_wings.append(w)
	Forme.mi(eagle, Forme.box(0.45, 0.04, 0.4), white, Vector3(-0.68, 0.02, 0))
	eagle.visible = false


func _launch_eagle() -> void:
	eagle_on = true
	eagle_hit = false
	eagle_dir = 1.0 if rng.randf() < 0.5 else -1.0
	var base := walker.position + Vector3(-eagle_dir * 26.0, EYE_H + rng.randf_range(0.2, 1.4), -7.0)
	eagle.position = base
	eagle.visible = true
	Forme.sfx(self, "aquila.wav", -3.0)
	hud.notice("UN'AQUILA!   " + (">>>" if eagle_dir > 0.0 else "<<<"))


func _update_eagle(delta: float) -> void:
	if not eagle_on:
		return
	eagle.position.x += eagle_dir * 11.0 * delta
	# picchiata verso di te quando e' vicina
	var near := clampf(1.0 - absf(eagle.position.x - walker.position.x) / 14.0, 0.0, 1.0)
	eagle.position.z = lerpf(eagle.position.z, walker.position.z - 7.0 + near * 5.4, minf(1.0, delta * 3.0))
	eagle.rotation.y = 0.0 if eagle_dir > 0.0 else PI
	var flap := sin(t * 14.0) * 0.6
	eagle_wings[0].rotation.x = flap
	eagle_wings[1].rotation.x = -flap
	if not eagle_hit and state == S.PLAY and absf(eagle.position.x - walker.position.x) < 1.2:
		eagle_hit = true
		_shock(eagle_dir * 0.55, "")
		Forme.sfx(self, "urto.wav", -2.0)
		hud.say("", "L'aquila ti ha scambiato per una carcassa.", Color(1.0, 0.8, 0.5))
	if absf(eagle.position.x - walker.position.x) > 32.0:
		eagle_on = false
		eagle.visible = false


# ------------------------------------------------------------ vento (strisce d'aria)

func _build_streaks() -> void:
	streak_mat = Forme.mat("striscia_vento", "", {"albedo_color": Color(1, 1, 1, 0.0), "transparency": BaseMaterial3D.TRANSPARENCY_ALPHA,
		"shading_mode": BaseMaterial3D.SHADING_MODE_UNSHADED, "cull_mode": BaseMaterial3D.CULL_DISABLED, "no_depth_test": false})
	for i in 40:
		var s := Forme.mi(self, Forme.box(1.6, 0.012, 0.012), streak_mat, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, false)
		s.position = Vector3(rng.randf_range(-12, 12), rng.randf_range(-1.0, 3.5), rng.randf_range(-12, -1.5))
		streaks.append(s)


func _update_streaks(delta: float) -> void:
	wind_alpha = lerpf(wind_alpha, 0.45 if gust_on > 0.0 else 0.0, minf(1.0, delta * 4.0))
	streak_mat.albedo_color = Color(1, 1, 1, wind_alpha)
	if wind_snd != null:
		wind_snd.volume_db = lerpf(-24.0, -6.0, wind_alpha / 0.45)
	if wind_alpha < 0.01:
		return
	for s in streaks:
		s.position.x += gust_dir * 22.0 * delta
		var rel := s.position.x - walker.position.x
		if rel * gust_dir > 12.0:
			s.position.x = walker.position.x - gust_dir * 12.0
			s.position.y = walker.position.y + rng.randf_range(-1.0, 3.5)
			s.position.z = walker.position.z + rng.randf_range(-12, -1.5)


# ------------------------------------------------------------ HUD e partita

func _after_hud() -> void:
	hud.show_meter("EQUILIBRIO", Color(0.35, 0.85, 1.0))
	hud.set_meter(100.0)
	wind_snd = Forme.player(self, "vento.ogg", -24.0, true)
	wind_snd.play()


func _on_start() -> void:
	gust_t = rng.randf_range(4.0, 6.0)
	eagle_t = rng.randf_range(9.0, 12.0)


func _shock(v: float, txt: String) -> void:
	lean_v += v
	shake = 1.0
	if txt != "":
		hud.notice(txt + ("   >>>" if v > 0.0 else "   <<<"))


func _on_mom_bad(timeout: bool) -> void:
	_shock((1.0 if rng.randf() < 0.5 else -1.0) * (0.32 if timeout else 0.26), "La mamma urla nel telefono!")


func _update_level(delta: float, diff: float) -> void:
	prog = clampf(t_play / level_time, 0.0, 1.0)
	var dir := 0.0
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
		dir -= 1.0
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
		dir += 1.0
	# raffiche: prima l'avviso, poi la spinta
	gust_t -= delta
	if gust_t <= 0.0 and gust_warn <= 0.0 and gust_on <= 0.0:
		gust_dir = 1.0 if rng.randf() < 0.5 else -1.0
		gust_pow = rng.randf_range(0.9, 1.25) * (1.0 + diff * 0.45)
		gust_warn = 0.9
		hud.notice("RAFFICA DI VENTO  " + (">>>" if gust_dir > 0.0 else "<<<"))
	if gust_warn > 0.0:
		gust_warn -= delta
		if gust_warn <= 0.0:
			gust_on = rng.randf_range(1.4, 2.2)
	var wind := 0.0
	if gust_on > 0.0:
		gust_on -= delta
		wind = gust_dir * gust_pow * sin(clampf(gust_on / 0.5, 0.0, 1.0) * PI * 0.5)
		if gust_on <= 0.0:
			gust_t = rng.randf_range(4.0, 6.5) - diff * 1.8
	eagle_t -= delta
	if eagle_t <= 0.0 and not eagle_on:
		_launch_eagle()
		eagle_t = rng.randf_range(10.0, 14.0) - diff * 3.0
	# pendolo rovesciato: piu' sei storto piu' cadi, A / D ti raddrizzano
	var k := 1.7 + diff * 0.9
	var noise := drift.get_noise_1d(t_play * 1.0) * (0.55 + diff * 0.4)
	lean_v += (k * sin(lean) + dir * CTRL + wind + noise) * delta
	lean_v *= 1.0 - DAMP * delta
	lean += lean_v * delta
	hud.set_meter((1.0 - absf(lean) / MAX_LEAN) * 100.0)
	hud.set_stress(maxf(ansia / 100.0, clampf((absf(lean) / MAX_LEAN - 0.4) / 0.6, 0.0, 1.0)))
	if absf(lean) > MAX_LEAN:
		_fall()


func _fall() -> void:
	_begin_ending()
	fall_t = 0.0
	fall_v = Vector3(signf(lean) * 2.2, 1.2, 0)
	fall_spin = signf(lean)
	hud.notice("NOOOOOOO")
	Forme.sfx(self, "caduta.wav", 0.0)


func _time_up() -> void:
	prog = 1.0
	_finish(true, win_text)


func _animate(delta: float) -> void:
	shake = maxf(0.0, shake - delta * 2.5)
	_update_eagle(delta)
	_update_streaks(delta)
	if state == S.ENDING:
		_update_fall(delta)
		return
	if state == S.INTRO:
		# in attesa: piccolo ondeggiare, guardi il vuoto
		lean = sin(t * 0.9) * 0.05
		eagle_t -= delta
		if eagle_t <= 0.0 and not eagle_on:
			_launch_eagle()
			eagle_t = 9.0
	_update_wire()
	var s := prog * WIRE_LEN
	walker.position = Vector3(0, _wire_y(s), lerpf(wire_a.z, wire_b.z, prog))
	# passi lenti sul cavo
	var step := s / 0.55 * PI
	var sh := Vector3(rng.randf_range(-1, 1), rng.randf_range(-1, 1), 0) * shake * 0.02
	cam.position = Vector3(sin(step * 0.5) * 0.02 + sin(lean) * 0.6, EYE_H + absf(sin(step)) * 0.015, 0) + sh
	cam.rotation = Vector3(deg_to_rad(CAM_PITCH) + absf(sin(step)) * 0.006, 0, -lean * 0.75 + sh.x * 0.6)
	# l'asta resta "piu' orizzontale" della testa (la tieni per bilanciarti) e oscilla un po' in ritardo
	rig.rotation = Vector3(0, 0, lean * 0.45 + sin(t * 1.3) * 0.01)
	rig.position = Vector3(0, -0.29 - absf(sin(step)) * 0.008, -0.6)
	# cartelli che dondolano al vento
	for i in signs.size():
		signs[i].rotation.x = sin(t * 1.4 + float(i)) * 0.08 + wind_alpha * 0.25 * gust_dir
		signs[i].rotation.z = sin(t * 1.1 + float(i) * 2.0) * 0.05


func _update_fall(delta: float) -> void:
	fall_t += delta
	fall_v.y -= 9.8 * delta
	walker.position += fall_v * delta
	cam.rotation.z = lerpf(cam.rotation.z, -fall_spin * 1.6, minf(1.0, delta * 2.0))
	cam.rotation.x = lerpf(cam.rotation.x, 1.1, minf(1.0, delta * 1.5))   # guardi in su: il cavo che si allontana
	rig.position += Vector3(fall_spin * 0.6, 0.9, 0.2) * delta
	rig.rotation.z += fall_spin * 3.0 * delta
	hud.set_stress(1.0)
	if fall_t > 2.6:
		_finish(false, "Sei caduto per 800 metri.\nLa mamma: \"Te l'avevo detto\ndi metterti la canottiera.\"")
