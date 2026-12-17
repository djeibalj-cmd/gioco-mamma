extends "res://livello_base.gd"
# LIVELLO 13: LA DIVINA CHIAMATA - I. INFERNO
# Prima parte della commedia (13 Inferno, 14 Purgatorio, 15 Paradiso). La mamma, come Beatrice, ti aspetta
# in cima al Paradiso: per arrivarci devi prima cadere fino in fondo all'Inferno. Ti guida Nonno Virgilio.
# Cadi a testa in giu' nell'imbuto dell'Inferno; vedi la sezione del pozzo e ti sposti dentro:
#   W A S D (o frecce / levetta)   sposti il corpo mentre cadi
#   I / O / P                      rispondi alla mamma (prende anche all'Inferno: ha un operatore suo)
# Ogni girone ha la sua pena (il contrappasso) per chi ha trattato male la mamma al telefono.
# Le BRUCIATURE piene = game over. (I lumini non ci sono piu': tolti su richiesta dell'utente.)

const Commedia := preload("res://commedia.gd")

const PLANE_Y := -1.2           # dove sta il tuo corpo: gli ostacoli ti colpiscono quando passano di qui
const R_MAX := 2.35             # quanto puoi allontanarti dal centro del pozzo
const R_TUNNEL := 3.7
const SEG_H := 12.0
const SEG_N := 8
const SPAWN_Y := -78.0
const MOVE := 5.2
const HIT_BURN := 22.0
const WALL_BURN := 14.0

# i gironi: [inizio (secondi), nome, cosa dice Virgilio]
const GIRONI := [
	[0.0, "I GIRONE - IL LIMBO", "Qui stanno quelli che non rispondevano mai. Ora gli piovono addosso macigni grandi come case. Come i silenzi che facevano."],
	[14.0, "II GIRONE - LA BUFERA", "Quelli che uscivano la sera invece di richiamare. Il vento li sbatte di qua e di la'. Tieniti!"],
	[28.0, "III GIRONE - I GOLOSI", "Quelli che lasciavano il piatto a meta'. Qui piove la pietra lavica: dura come le polpette della nonna. Per l'eternita'."],
	[42.0, "IV GIRONE - IL VISUALIZZATO", "Quelli che lasciavano la mamma con le due spunte blu. Le spunte ora girano. E tagliano."],
	[56.0, "V GIRONE - I BUGIARDI", "Quelli che dicevano \"sto arrivando\" ed erano ancora a letto. Le porte qui sono strette. Mira al buco!"],
]
const VIRGILIO_EXTRA := [
	"Figliolo, io sono morto nel 1987 e tua nonna mi chiama ancora.",
	"Non guardare in basso. Cioe', guarda in basso: stai cadendo li'.",
	"Tua madre, lassu', ha gia' chiamato tre volte il Paradiso per sapere se hai mangiato.",
	"Questo posto e' come il condominio di tua zia. Ma fa piu' fresco.",
]


class Lumini extends Control:
	var n := 0
	var flash := 0.0
	var font: Font
	var t := 0.0

	func _process(delta: float) -> void:
		t += delta
		flash = maxf(0.0, flash - delta * 2.0)
		queue_redraw()

	func _draw() -> void:
		var p := Vector2(30, 205)
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.08, 0.02, 0.0, 0.75)
		sb.set_corner_radius_all(14)
		sb.border_color = Color(1.0, 0.65, 0.2, 0.6 + flash * 0.4)
		sb.set_border_width_all(2)
		draw_style_box(sb, Rect2(p, Vector2(190, 56)))
		# la fiammella
		var c := p + Vector2(30, 30)
		var s := 1.0 + 0.08 * sin(t * 9.0) + flash * 0.4
		draw_colored_polygon(PackedVector2Array([c + Vector2(0, -20) * s, c + Vector2(11, 2) * s, c + Vector2(0, 12) * s, c + Vector2(-11, 2) * s]), Color(1.0, 0.55, 0.1))
		draw_colored_polygon(PackedVector2Array([c + Vector2(0, -9) * s, c + Vector2(6, 4) * s, c + Vector2(0, 10) * s, c + Vector2(-6, 4) * s]), Color(1.0, 0.95, 0.55))
		draw_string(font, p + Vector2(56, 37), tr("LUMINI  x %d") % n, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color(1.0, 0.9, 0.6))


var cam: Camera3D
var ui: Lumini
var segs: Array[Node3D] = []
var embers: Array[MeshInstance3D] = []
var obs: Array = []                     # {"n": Node3D, "kind": String, "y": float, ...}
var arms: Node3D
var lucifero: Node3D
var hole_shader: Shader
var env: Environment

var pos := Vector2.ZERO                 # posizione nel pozzo (x, z)
var vel := Vector2.ZERO
var wind := Vector2.ZERO
var wind_t := 0.0
var wind_cool := 3.0
var burn := 0.0
var lumini := 0
var spawn_t := 1.5
var lume_t := 1.0
var girone := -1
var hurt := 0.0
var fall_speed := 22.0
var ending_t := -1.0
var sfoca: ColorRect
var virgilio_t := 9.0
var sbagli := 0
var sizzle: AudioStreamPlayer


func _init() -> void:
	level_num = 13
	level_name = "INFERNO"
	level_time = 62.0
	next_scene = "res://purgatorio3d.tscn"
	music_file = "musica_inferno.ogg"
	music_db = -13.0
	q_slow = 5.6
	q_fast = 3.6
	gap_min = 1.8
	gap_max = 3.0
	intro_text = "Nel mezzo del cammin di nostra vita, la mamma ti chiamo'.\nE tu non rispondesti.\n\nOra lei ti aspetta in cima al Paradiso, come Beatrice.\nMa prima si scende. Fino in fondo. Ti guida Nonno Virgilio.\n\nW A S D    ti sposti mentre cadi (schiva le pene dei gironi)\nI / O / P (1 / 2 / 3)    rispondi alla mamma\n\nArriva vivo fino in fondo (62 secondi): li' ti aspetta LUCIFERO."
	win_text = "Sei passato in mezzo a Lucifero\ne sei uscito dall'altra parte della Terra.\nVirgilio: \"Lui ha detto che salutava tua madre.\nSi conoscono. Non chiedere.\""
	ansia_lose_text = "La mamma e' scesa all'Inferno a prenderti.\nCon la ciabatta.\nAnche Lucifero si e' nascosto."
	mom_questions = [
		{"q": "Dove sei? Si sente un caldo da qui!", "a": ["In un posto caldo, mamma. Tranquilla.", "All'Inferno", "In sauna con gli amici"], "good": 0},
		{"q": "Ti sei messo la maglietta della salute?", "a": ["Sì mamma, anche qui", "Mamma, è l'Inferno", "Sto bruciando, non serve"], "good": 0},
		{"q": "Chi è quel signore che parla? Ti fai accompagnare dagli sconosciuti?", "a": ["È il nonno di un amico, mamma", "È Virgilio, un poeta morto", "Non lo so, mi ha preso per mano"], "good": 0},
		{"q": "Hai mangiato? Lì sotto si mangia?", "a": ["Ho mangiato prima di cadere", "Piovono sassi, mamma", "No"], "good": 0},
		{"q": "Perché urli? Cos'è questo rumore?", "a": ["È la TV, mamma", "Sto cadendo in un pozzo infinito", "Stanno torturando uno"], "good": 0},
		{"q": "Ti ho visto online e non mi hai risposto. Spiegami.", "a": ["Ti stavo per chiamare io", "Ero impegnato a cadere", "Non ero io, era il telefono"], "good": 0},
		{"q": "A che ora torni? Così butto la pasta.", "a": ["Tra un'oretta, mamma", "Dipende da quanto è profondo", "Mai, probabilmente"], "good": 0},
		{"q": "Lo sai che la zia Carmela è in Paradiso? Almeno lei.", "a": ["Bene, la saluto quando arrivo", "Ne dubito fortemente", "Qui sotto c'è il suo gatto"], "good": 0},
	]


# ------------------------------------------------------------ scena

func _build_level() -> void:
	env = make_env({"ambient_light_energy": 0.3, "tonemap_exposure": 1.0, "glow_intensity": 1.1, "glow_bloom": 0.15, "glow_hdr_threshold": 0.9,
		"fog_enabled": true, "fog_light_color": Color(0.2, 0.055, 0.025), "fog_density": 0.018, "fog_sky_affect": 1.0,
		"adjustment_saturation": 0.85, "adjustment_contrast": 1.15, "background_mode": Environment.BG_COLOR, "background_color": Color(0.12, 0.01, 0.0)}, {
		"sky_top_color": Color(0.3, 0.03, 0.0), "sky_horizon_color": Color(0.5, 0.1, 0.0), "ground_bottom_color": Color(0.2, 0.02, 0.0),
		"ground_horizon_color": Color(0.5, 0.1, 0.0)})
	hole_shader = Shader.new()
	hole_shader.code = """
shader_type spatial;
render_mode cull_disabled;
uniform vec2 buco = vec2(0.0, 0.0);
uniform float raggio = 1.0;
uniform float bordo = 3.7;
uniform sampler2D roccia : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D vene : source_color, filter_linear_mipmap, repeat_enable;
varying vec2 p;
void vertex() { p = VERTEX.xz; }
void fragment() {
	float d = distance(p, buco);
	if (d < raggio || length(p) > bordo) discard;
	float e = smoothstep(raggio + 0.25, raggio, d);
	vec3 r = texture(roccia, p * 0.3).rgb * 2.2;
	ALBEDO = mix(r, vec3(1.0, 0.45, 0.05), e);
	EMISSION = vec3(1.0, 0.35, 0.02) * e * 4.0 + texture(vene, p * 0.3).rgb * 2.0 + r * 0.22;
	ROUGHNESS = 0.9;
}
"""
	# parete: roccia infernale grezza (bordeaux/cremisi) con vene di lava che brillano da sole
	var rock := _mat_roccia("parete_inferno", 1.0)
	var lava := Forme.mat("lava_fessura", "", {"albedo_color": Color(1.0, 0.42, 0.06), "emission_enabled": true, "emission": Color(1.0, 0.36, 0.04),
		"emission_energy_multiplier": 3.0, "cull_mode": BaseMaterial3D.CULL_DISABLED, "shading_mode": BaseMaterial3D.SHADING_MODE_UNSHADED})
	_wall_params()
	for k in SEG_N:
		var s := Node3D.new()
		s.position.y = -float(k) * SEG_H
		add_child(s)
		# il pozzo non e' un cilindro: e' scavato nella montagna, ogni pezzo combacia col successivo
		Forme.mi(s, _tunnel_mesh(k), rock, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, false)
		# una fessura di lava che corre sulla parete, e speroni di roccia sporgenti
		Forme.mi(s, _fessura_mesh(k), lava, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, false)
		for j in 4:
			var a := float(j) / 4.0 * TAU + float(k) * 0.9 + 0.4
			var yy := -5.0 - float((j * 3 + k) % 5)
			var rr := _r_wall(a, float(k) * SEG_H - yy) - 0.15
			var sp := Forme.mi(s, _rock_mesh((j + k * 4) % ROCK_VARIANTS), _mat_roccia("sperone_inferno", 1.15), Vector3(cos(a), 0, sin(a)) * rr + Vector3(0, yy, 0),
				Vector3(rng.randf() * 40.0, -rad_to_deg(a), rng.randf() * 30.0), Vector3(0.75, 0.38, 0.6), false)
			sp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var lamp := OmniLight3D.new()
		lamp.position = Vector3(0, -2.0, 0)
		Forme.put(lamp, {"light_color": Color(1.0, 0.5, 0.25), "light_energy": 2.6, "omni_range": 8.5, "shadow_enabled": false})
		s.add_child(lamp)
		segs.append(s)
	# braci che salgono
	var ember := Forme.mat("brace", "", {"albedo_color": Color(1.0, 0.6, 0.2), "emission_enabled": true, "emission": Color(1.0, 0.5, 0.1),
		"emission_energy_multiplier": 6.0, "shading_mode": BaseMaterial3D.SHADING_MODE_UNSHADED})
	for k in 40:
		var e := Forme.mi(self, Forme.sphere(0.03, 6), ember, Vector3(rng.randf_range(-3, 3), rng.randf_range(-40, 0), rng.randf_range(-3, 3)), Vector3.ZERO, Vector3.ONE, false)
		embers.append(e)
	# bagliore della lava che sale dal fondo: illumina i massi mentre ti arrivano incontro (non sono sagome nere)
	var fondo := OmniLight3D.new()
	Forme.put(fondo, {"light_color": Color(1.0, 0.45, 0.18), "light_energy": 2.2, "omni_range": 18.0, "omni_attenuation": 0.8, "shadow_enabled": false})
	fondo.position = Vector3(0, -9.0, 0)
	add_child(fondo)
	# luce dall'alto di lato (la bocca del pozzo): da' forma ai massi lungo tutta la caduta
	var cima := SpotLight3D.new()
	Forme.put(cima, {"light_color": Color(1.0, 0.8, 0.66), "light_energy": 3.0, "spot_range": 85.0, "spot_angle": 32.0, "spot_attenuation": 0.3, "shadow_enabled": false})
	cima.position = Vector3(2.0, 2.0, 1.2)
	cima.rotation_degrees = Vector3(-90, 0, 0)
	add_child(cima)
	cam = make_camera(78.0, 80.0)
	cam.rotation_degrees = Vector3(-90, 0, 0)
	add_child(cam)
	_build_arms()
	_build_lucifero()


# ------------------------------------------------------------ roccia del pozzo

const ROCK_VARIANTS := 8
var _wall := []                 # onde che deformano la parete: [ampiezza, n giro, m lungo il pozzo, fase]
var _rock_cache := {}


func _wall_params() -> void:
	var r := RandomNumberGenerator.new()
	r.seed = 1300
	# n e m interi: la parete si ripete esattamente ogni giro e ogni SEG_N*SEG_H metri (niente cuciture)
	var spec := [[0.30, 1, 2], [0.26, 2, 3], [0.2, 3, 5], [0.14, 4, 7], [0.12, 5, 9], [0.09, 7, 13], [0.07, 9, 17], [0.05, 12, 24], [0.04, 15, 31], [0.03, 19, 40], [0.025, 25, 53]]
	for w in spec:
		_wall.append([float(w[0]), float(w[1]) * (1 if r.randf() < 0.5 else -1), float(w[2]), r.randf() * TAU])


# raggio della parete all'angolo th, a v metri dall'inizio del giro del pozzo
func _r_wall(th: float, v: float) -> float:
	var r := R_TUNNEL + 0.25
	var k := TAU / (SEG_H * SEG_N)
	for w in _wall:
		r += float(w[0]) * sin(float(w[1]) * th + float(w[2]) * k * v + float(w[3]))
	return r


func _tunnel_mesh(seg: int) -> ArrayMesh:
	var NA := 64
	var NV := 30
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var pts := []
	for i in NV + 1:
		var y := -SEG_H * float(i) / float(NV)
		var v := float(seg) * SEG_H - y
		for j in NA + 1:
			var th := TAU * float(j) / float(NA)
			var r := _r_wall(th, v)
			var p := Vector3(cos(th) * r, y, sin(th) * r)
			# normale: dalle derivate della superficie, rivolta verso il centro del pozzo
			var e := 0.01
			var pa := Vector3(cos(th + e) * _r_wall(th + e, v), y, sin(th + e) * _r_wall(th + e, v)) - p
			var pv := Vector3(cos(th) * _r_wall(th, v + e), y - e, sin(th) * _r_wall(th, v + e)) - p
			var nrm := pa.cross(pv).normalized()
			if nrm.dot(Vector3(p.x, 0, p.z)) > 0.0:
				nrm = -nrm
			st.set_normal(nrm)
			# UV: 5 ripetizioni sul giro, una ogni 4 m in altezza (12 m = 3 esatte: combacia col pezzo dopo)
			st.set_uv(Vector2(5.0 * float(j) / float(NA), v / 4.0))
			st.add_vertex(p)
	for i in NV:
		for j in NA:
			var a := i * (NA + 1) + j
			var b := a + NA + 1
			st.add_index(a)
			st.add_index(a + 1)
			st.add_index(b)
			st.add_index(a + 1)
			st.add_index(b + 1)
			st.add_index(b)
	st.generate_tangents()
	return st.commit()


func _fessura_mesh(seg: int) -> ArrayMesh:
	# una crepa di lava sottile e storta che taglia la parete (spessa al centro, a punta ai capi)
	var r := RandomNumberGenerator.new()
	r.seed = 77 + seg
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for arc in 2:
		var th0 := r.randf() * TAU
		var span := r.randf_range(1.2, 2.4)
		var y0 := -r.randf_range(1.5, 10.0)
		var n := 40
		var prev := []
		for i in n + 1:
			var f := float(i) / float(n)
			var th := th0 + span * f
			var y := y0 + 0.5 * sin(f * 9.0 + float(seg)) + 0.18 * sin(f * 31.0)
			var w := 0.032 * sin(f * PI) * (0.55 + 0.45 * sin(f * 23.0))
			var rr := _r_wall(th, float(seg) * SEG_H - y) - 0.03
			var c := Vector3(cos(th) * rr, y, sin(th) * rr)
			var cur := [c + Vector3(0, w, 0), c - Vector3(0, w, 0)]
			if i > 0:
				for q in [prev[0], prev[1], cur[0], prev[1], cur[1], cur[0]]:
					st.add_vertex(q)
			prev = cur
	return st.commit()


func _mat_roccia(key: String, scuro: float) -> StandardMaterial3D:
	# parete: roccia rossa della montagna; massi e speroni: basalto scuro con chiazze ossidate (si staccano dalla parete)
	var base := "masso_lavico" if key == "masso_inferno" else "roccia_infernale"
	var chiaro := 1.4 if base == "masso_lavico" else 1.1
	var m := Forme.mat(key, base, {"albedo_color": Color(1.0, 0.97, 0.95) * chiaro * scuro, "cull_mode": BaseMaterial3D.CULL_DISABLED,
		"normal_scale": 1.5, "roughness": 1.0, "vertex_color_use_as_albedo": true})
	if not m.emission_enabled:
		m.emission_enabled = true
		m.emission = Color(1.0, 0.5, 0.15)
		m.emission_texture = Forme.tex(base + "_e.png")
		m.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY     # brillano solo le vene di lava
		m.emission_energy_multiplier = 2.4
		if key != "parete_inferno":
			m.uv1_triplanar = true
			m.uv1_scale = Vector3(1.15, 1.15, 1.15)
			m.normal_scale = 2.0
		# i massi che cadono hanno un bordino giallo acceso: si vedono subito contro la parete rossa
		if key == "masso_inferno":
			m.next_pass = _mat_bordino()
	return m


func _mat_bordino() -> ShaderMaterial:
	# contorno "a guscio": la stessa roccia un filo piu' grande, a tinta piena, con le facce verso la camera
	# scartate (la mesh dei massi ha il verso dei triangoli rovesciato: cull_back = si vede solo il guscio dietro)
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode unshaded, cull_back, depth_draw_opaque, fog_disabled;
uniform vec4 colore : source_color = vec4(0.82, 0.40, 0.05, 1.0);
uniform float spessore = 0.009;
void vertex() {
	VERTEX += normalize(VERTEX) * spessore;     // i massi sono centrati: si gonfia verso fuori
}
void fragment() {
	ALBEDO = colore.rgb;
}
"""
	var mat := ShaderMaterial.new()
	mat.shader = sh
	return mat


# masso irregolare: sfera deformata dal rumore, tagliata da qualche faccia piatta (come una roccia spaccata),
# con l'ombra nelle conche dipinta nei vertici
func _rock_mesh(variant: int) -> ArrayMesh:
	if _rock_cache.has(variant):
		return _rock_cache[variant]
	var nz := FastNoiseLite.new()
	nz.seed = 31 + variant * 17
	nz.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	nz.frequency = 0.9
	nz.fractal_octaves = 4
	var r := RandomNumberGenerator.new()
	r.seed = 500 + variant
	var cuts := []
	for i in 4:
		var d := Vector3(r.randf_range(-1, 1), r.randf_range(-1, 1), r.randf_range(-1, 1)).normalized()
		cuts.append([d, r.randf_range(0.62, 0.85)])
	var stretch := Vector3(r.randf_range(0.85, 1.2), r.randf_range(0.75, 1.0), r.randf_range(0.85, 1.2))
	var RINGS := 30
	var SEGS := 48
	var grid := []
	var by_key := {}
	for i in RINGS + 1:
		var row := []
		var phi := PI * float(i) / float(RINGS)
		for j in SEGS + 1:
			var th := TAU * float(j) / float(SEGS)
			var d := Vector3(sin(phi) * cos(th), cos(phi), sin(phi) * sin(th))
			var n1 := nz.get_noise_3dv(d * 1.3)
			var ridge := 1.0 - absf(nz.get_noise_3dv(d * 3.1 + Vector3(9, 9, 9)))
			var fine := nz.get_noise_3dv(d * 7.5 + Vector3(3, 5, 1))
			var grit := nz.get_noise_3dv(d * 16.0 + Vector3(7, 2, 8))
			var h := 0.82 + 0.22 * n1 + 0.08 * ridge + 0.045 * fine + 0.015 * grit
			var p := d * h * stretch
			for cdat in cuts:
				var cn: Vector3 = cdat[0]
				var off: float = cdat[1]
				var dd := p.dot(cn)
				if dd > off:
					p -= cn * (dd - off) * 0.92
			row.append(p)
			by_key[_vkey(p)] = Vector3.ZERO
		grid.append(row)
	# normali morbide anche lungo le cuciture della sfera (vertici uguali = stessa normale)
	for i in RINGS:
		for j in SEGS:
			var tri := [[grid[i][j], grid[i + 1][j], grid[i][j + 1]], [grid[i][j + 1], grid[i + 1][j], grid[i + 1][j + 1]]]
			for t3 in tri:
				var fn: Vector3 = (t3[1] - t3[0]).cross(t3[2] - t3[0])
				for q in t3:
					by_key[_vkey(q)] += fn
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in RINGS:
		for j in SEGS:
			# ordine dei vertici: faccia davanti verso l'esterno (sennò Godot gira le normali e il masso esce nero)
			for q in [grid[i][j], grid[i][j + 1], grid[i + 1][j], grid[i][j + 1], grid[i + 1][j + 1], grid[i + 1][j]]:
				var nn: Vector3 = by_key[_vkey(q)]
				if nn.dot(q) < 0.0:
					nn = -nn
				nn = nn.normalized()
				# ombra nelle conche (piu' vicine al centro), un po' di basalto scuro qua e la'
				var cav := clampf((q.length() - 0.62) / 0.35, 0.0, 1.0)
				var spot := clampf(nz.get_noise_3dv(q * 2.4 + Vector3(4, 1, 7)) * 2.0 + 0.2, 0.0, 1.0)
				var k := lerpf(0.5, 1.0, cav) * lerpf(1.0, 0.7, spot)
				st.set_color(Color(k, k * 0.96, k * 0.95))
				st.set_normal(nn)
				st.add_vertex(q)
	var m := st.commit()
	_rock_cache[variant] = m
	return m


func _vkey(p: Vector3) -> Vector3i:
	return Vector3i(roundi(p.x * 1000.0), roundi(p.y * 1000.0), roundi(p.z * 1000.0))


func _build_arms() -> void:
	# le tue braccia allargate (stai cadendo a testa in giu', vedi le mani ai lati)
	arms = Node3D.new()
	cam.add_child(arms)
	var skin := Forme.mat("pelle_paziente", "pelle_umana", {"albedo_color": Color(0.95, 0.78, 0.68), "subsurf_scatter_enabled": true, "subsurf_scatter_strength": 0.35, "subsurf_scatter_skin_mode": true, "rim_enabled": true, "rim": 0.3, "rim_tint": 0.5})
	var sleeve := Forme.mat("maglia_inferno", "lino", {"albedo_color": Color(0.85, 0.85, 0.82)})
	for sx in [-1.0, 1.0]:
		Forme.mi(arms, Forme.capsule(0.07, 0.6), sleeve, Vector3(sx * 0.52, -0.42, -0.35), Vector3(-20, 0, sx * 70.0), Vector3.ONE, false)
		Forme.mi(arms, Forme.sphere(1.0, 12), skin, Vector3(sx * 0.8, -0.33, -0.5), Vector3.ZERO, Vector3(0.07, 0.05, 0.09), false)


func _build_lucifero() -> void:
	# in fondo al pozzo: la piattaforma di roccia dove aspetta Lucifero (lucifero3d.tscn), circondata dalla lava
	lucifero = Node3D.new()
	lucifero.position = Vector3(0, -120, 0)
	lucifero.visible = false
	add_child(lucifero)
	var rock := _mat_roccia("roccia_fondo", 1.0)
	var lava := Forme.mat("lava_fondo", "", {"albedo_color": Color(1.0, 0.4, 0.08), "emission_enabled": true, "emission": Color(1.0, 0.38, 0.06),
		"emission_energy_multiplier": 5.0, "shading_mode": BaseMaterial3D.SHADING_MODE_UNSHADED})
	Forme.mi(lucifero, Forme.cyl(40.0, 40.0, 0.2, 48), lava, Vector3(0, -1.2, 0), Vector3.ZERO, Vector3.ONE, false)
	Forme.mi(lucifero, Forme.cyl(9.0, 9.6, 2.0, 40), rock, Vector3(0, 0, 0), Vector3.ZERO, Vector3.ONE, false)
	# una sagoma con le corna al centro: e' lui
	var dark := Forme.mat("sagoma_lucifero", "", {"albedo_color": Color(0.02, 0.0, 0.0), "shading_mode": BaseMaterial3D.SHADING_MODE_UNSHADED})
	var eye := Forme.mat("occhio_lucifero", "", {"albedo_color": Color(1, 0.9, 0.3), "emission_enabled": true, "emission": Color(1.0, 0.8, 0.2), "emission_energy_multiplier": 8.0})
	Forme.mi(lucifero, Forme.sphere(1.0, 16), dark, Vector3(0, 1.4, 0), Vector3.ZERO, Vector3(1.3, 0.6, 1.0), false)
	for sx in [-1.0, 1.0]:
		Forme.mi(lucifero, Forme.cyl(0.0, 0.35, 1.6, 8), dark, Vector3(sx * 1.0, 1.9, -0.2), Vector3(-25, 0, sx * -40.0), Vector3.ONE, false)
		Forme.mi(lucifero, Forme.sphere(0.16, 8), eye, Vector3(sx * 0.35, 2.0, 0.55), Vector3.ZERO, Vector3.ONE, false)
	var l := OmniLight3D.new()
	Forme.put(l, {"light_color": Color(1.0, 0.45, 0.1), "light_energy": 6.0, "omni_range": 40.0, "shadow_enabled": false})
	l.position = Vector3(0, 6, 0)
	lucifero.add_child(l)


func _after_hud() -> void:
	hud.show_meter("BRUCIATURE", Color(1.0, 0.45, 0.1))
	hud.set_meter(0.0)
	var lay := CanvasLayer.new()
	lay.layer = 4
	add_child(lay)
	sizzle = Forme.player(self, "vento.ogg", -40.0, true)
	# all'inizio della commedia si riparte da zero
	Commedia.salva(Commedia.DEFAULT)


func _on_start() -> void:
	sizzle.play()


# ------------------------------------------------------------ gioco

func _update_level(delta: float, diff: float) -> void:
	# girone attuale
	var g := 0
	for i in GIRONI.size():
		if t_play >= float(GIRONI[i][0]):
			g = i
	if g != girone:
		girone = g
		hud.notice(tr(GIRONI[g][1]))
		hud.say("Nonno Virgilio", GIRONI[g][2], Commedia.VIRGILIO_COL)
		virgilio_t = 8.0
	virgilio_t -= delta
	if virgilio_t <= 0.0:
		virgilio_t = rng.randf_range(10.0, 14.0)
		hud.say("Nonno Virgilio", VIRGILIO_EXTRA[rng.randi() % VIRGILIO_EXTRA.size()], Commedia.VIRGILIO_COL)
	fall_speed = lerpf(20.0, 30.0, diff)
	# movimento
	var inp := Vector2.ZERO
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
		inp.x -= 1.0
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
		inp.x += 1.0
	if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
		inp.y -= 1.0
	if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
		inp.y += 1.0
	var st := Pad.stick()
	if st.length() > 0.2:
		inp = st
	if inp.length() > 1.0:
		inp = inp.normalized()
	vel = vel.lerp(inp * MOVE, minf(1.0, delta * 7.0))
	# la bufera del II girone (e un po' anche dopo)
	if g >= 1:
		wind_cool -= delta
		if wind_cool <= 0.0 and wind_t <= 0.0:
			var a := rng.randf() * TAU
			wind = Vector2(cos(a), sin(a)) * (3.4 if g == 1 else 2.2)
			wind_t = 1.6
			wind_cool = rng.randf_range(2.5, 4.0) if g == 1 else rng.randf_range(6.0, 9.0)
			hud.notice(tr("BUFERA!  ") + _arrow(wind))
	if wind_t > 0.0:
		wind_t -= delta
		vel += wind * delta * 3.0
	pos += vel * delta
	if pos.length() > R_MAX:
		pos = pos.normalized() * R_MAX
		burn += WALL_BURN * delta
		sizzle.volume_db = lerpf(sizzle.volume_db, -8.0, minf(1.0, delta * 8.0))
	else:
		sizzle.volume_db = lerpf(sizzle.volume_db, -40.0, minf(1.0, delta * 4.0))
	# ostacoli
	spawn_t -= delta
	if spawn_t <= 0.0:
		_spawn(g, diff)
	_move_obstacles(delta)
	hud.set_meter(burn)
	hud.set_stress(maxf(ansia / 100.0, clampf((burn - 50.0) / 50.0, 0.0, 1.0)))
	if burn >= 100.0:
		_finish(false, "Ti sei scottato troppo.\nVirgilio ti ha riportato su con l'ascensore di servizio.\nLa mamma ti aspetta con la crema per le scottature. E con la ciabatta.")


func _arrow(v: Vector2) -> String:
	var a := fposmod(rad_to_deg(v.angle()), 360.0)
	var dirs := ["→", "↘", "↓", "↙", "←", "↖", "↑", "↗"]
	return dirs[int(round(a / 45.0)) % 8]


func _spawn(g: int, diff: float) -> void:
	var gap := lerpf(1.75, 1.08, diff)
	match g:
		0:
			# pochi massi enormi: si vedono arrivare da lontano, facili da schivare
			_spawn_massi(2 if diff > 0.08 and rng.randf() < 0.4 else 1, 1.0, 1.4, 0.0)
		1:
			_spawn_massi(1, 1.05, 1.4, 0.0)
			gap *= 1.2
		2:
			# la pioggia di sassi: tanti, piu' piccoli
			_spawn_massi(3 + int(diff * 3.0), 0.42, 0.66, 2.2)
			gap *= 0.85
		3:
			_spawn_spunte()
			gap *= 1.25
		_:
			if rng.randf() < 0.75:
				_spawn_porta(lerpf(1.15, 0.85, diff))
			else:
				_spawn_spunte()
			gap *= 1.1
	spawn_t = gap


func _add_obs(n: Node3D, kind: String, extra: Dictionary) -> void:
	n.position.y = SPAWN_Y
	add_child(n)
	var o := {"n": n, "kind": kind, "y": SPAWN_Y, "done": false}
	o.merge(extra)
	obs.append(o)


func _spawn_massi(k: int, rmin: float, rmax: float, dy_step: float) -> void:
	var n := Node3D.new()
	var balls: Array = []
	var dy := 0.0
	var big := rmin >= 0.9
	for i in k:
		var r := rng.randf_range(rmin, rmax)
		var lim := 1.6 if big else 2.1
		var p := Vector2(rng.randf_range(-lim, lim), rng.randf_range(-lim, lim))
		# due massi grandi insieme: mai uno sopra l'altro, deve restare un varco
		for tries in 12:
			var ok := true
			for b in balls:
				if p.distance_to(b[0]) < r + float(b[1]) + 0.9:
					ok = false
			if ok:
				break
			p = Vector2(rng.randf_range(-lim, lim), rng.randf_range(-lim, lim))
		var piv := Node3D.new()
		piv.position = Vector3(p.x, dy, p.y)
		n.add_child(piv)
		var mi := Forme.mi(piv, _rock_mesh(rng.randi() % ROCK_VARIANTS), _mat_roccia("masso_inferno", 1.0), Vector3.ZERO,
			Vector3(rng.randf() * 360.0, rng.randf() * 360.0, rng.randf() * 360.0), Vector3.ONE * r, false)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var spin := Vector3(rng.randf_range(-1, 1), rng.randf_range(-1, 1), rng.randf_range(-1, 1)) * (0.8 if big else 2.0)
		balls.append([p, r, dy, piv, spin])
		dy -= dy_step
	_add_obs(n, "massi", {"balls": balls, "tail": -dy - dy_step if k > 1 else 0.0})


func _spawn_spunte() -> void:
	var n := Node3D.new()
	var blue := Forme.mat("spunta_blu", "", {"albedo_color": Color(0.2, 0.6, 1.0), "emission_enabled": true, "emission": Color(0.2, 0.6, 1.0), "emission_energy_multiplier": 3.0})
	var spin := rng.randf_range(0.9, 1.6) * (1.0 if rng.randf() < 0.5 else -1.0)
	# due spunte blu enormi che fanno da pala rotante (ognuna e' una "V")
	for off in [-0.42, 0.42]:
		var v := Node3D.new()
		v.position = Vector3(0, 0, off)
		n.add_child(v)
		Forme.mi(v, Forme.box(2.6, 0.22, 0.32), blue, Vector3(-1.0, 0, 0.55), Vector3(0, 30, 0), Vector3.ONE, false)
		Forme.mi(v, Forme.box(5.2, 0.22, 0.32), blue, Vector3(1.0, 0, -0.3), Vector3(0, -20, 0), Vector3.ONE, false)
	_add_obs(n, "spunte", {"ang": rng.randf() * TAU, "spin": spin})


func _spawn_porta(r: float) -> void:
	var n := Node3D.new()
	var a := rng.randf() * TAU
	var hc := Vector2(cos(a), sin(a)) * rng.randf_range(0.3, 1.5)
	var m := ShaderMaterial.new()
	m.shader = hole_shader
	m.set_shader_parameter("buco", hc)
	m.set_shader_parameter("raggio", r)
	m.set_shader_parameter("bordo", R_TUNNEL + 1.6)
	m.set_shader_parameter("roccia", Forme.tex("roccia_infernale_a.jpg"))
	m.set_shader_parameter("vene", Forme.tex("roccia_infernale_e.png"))
	Forme.mi(n, Forme.plane(R_TUNNEL * 2.9, R_TUNNEL * 2.9), m, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, false)
	var l := Label3D.new()
	Forme.put(l, {"text": "\"STO ARRIVANDO\"", "font_size": 72, "pixel_size": 0.0045, "modulate": Color(1, 0.85, 0.4), "outline_size": 12, "outline_modulate": Color(0.2, 0, 0)})
	# la scritta resta dentro il pozzo (la parete irregolare non la deve tagliare)
	var lp := -hc.normalized() * 1.25 if hc.length() > 0.1 else Vector2(0, 1.25)
	l.position = Vector3(lp.x, 0.05, lp.y)
	l.rotation_degrees = Vector3(-90, 0, 0)
	n.add_child(l)
	_add_obs(n, "porta", {"hc": hc, "r": r})


func _spawn_lumino() -> void:
	var n := Node3D.new()
	var p := Vector2(rng.randf_range(-1.9, 1.9), rng.randf_range(-1.9, 1.9))
	n.position = Vector3(p.x, 0, p.y)
	var fl := Forme.mat("lumino_fiamma", "", {"albedo_color": Color(1, 0.75, 0.3), "emission_enabled": true, "emission": Color(1.0, 0.7, 0.2),
		"emission_energy_multiplier": 9.0, "shading_mode": BaseMaterial3D.SHADING_MODE_UNSHADED})
	var cup := Forme.mat("lumino_vaso", "", {"albedo_color": Color(0.85, 0.1, 0.1), "roughness": 0.3, "transparency": BaseMaterial3D.TRANSPARENCY_ALPHA})
	var lid := Forme.mat("lumino_coperchio", "", {"albedo_color": Color(0.75, 0.6, 0.3), "metallic": 0.9, "roughness": 0.35})
	# un po' piu' grandi di prima (x1.35): vaso di vetro rosso, bordino dorato, fiamma
	Forme.mi(n, Forme.cyl(0.22, 0.18, 0.3, 16), cup, Vector3(0, -0.13, 0), Vector3.ZERO, Vector3.ONE, false)
	Forme.mi(n, Forme.cyl(0.225, 0.225, 0.035, 16), lid, Vector3(0, 0.03, 0), Vector3.ZERO, Vector3.ONE, false)
	Forme.mi(n, Forme.sphere(0.16, 12), fl, Vector3(0, 0.12, 0), Vector3.ZERO, Vector3(1, 1.6, 1), false)
	var lt := OmniLight3D.new()
	Forme.put(lt, {"light_color": Color(1, 0.7, 0.3), "light_energy": 1.8, "omni_range": 3.2, "shadow_enabled": false})
	n.add_child(lt)
	_add_obs(n, "lumino", {"c": p})


func _move_obstacles(delta: float) -> void:
	var keep: Array = []
	for o in obs:
		var y0: float = o["y"]
		var y1 := y0 + fall_speed * delta
		o["y"] = y1
		var n: Node3D = o["n"]
		n.position.y = y1
		match String(o["kind"]):
			"spunte":
				o["ang"] = float(o["ang"]) + float(o["spin"]) * delta
				n.rotation.y = float(o["ang"])
				if not o["done"] and y0 < PLANE_Y and y1 >= PLANE_Y:
					o["done"] = true
					# distanza dalla retta della pala (che passa per il centro)
					var a: float = -float(o["ang"])
					var d := absf(pos.x * sin(a) - pos.y * cos(a))
					if d < 0.75:
						_hit("Visualizzato e tagliato!")
			"porta":
				if not o["done"] and y0 < PLANE_Y and y1 >= PLANE_Y:
					o["done"] = true
					if pos.distance_to(o["hc"]) > float(o["r"]) - 0.25:
						_hit("Bugiardo! Hai sbattuto contro la porta!")
					else:
						Forme.sfx(self, "fruscio.wav", -6.0)
			"massi":
				for b in o["balls"]:
					var piv: Node3D = b[3]
					piv.rotation += b[4] * delta
					var by := y1 + float(b[2])
					var by0 := y0 + float(b[2])
					if by0 < PLANE_Y and by >= PLANE_Y and pos.distance_to(b[0]) < float(b[1]) * 0.88 + 0.28:
						_hit("Ti ha preso in pieno un macigno!" if float(b[1]) >= 0.9 else "Sasso in faccia!")
			"lumino":
				n.rotation.y += delta * 2.0
				if not o["done"] and y0 < PLANE_Y and y1 >= PLANE_Y and pos.distance_to(o["c"]) < 0.9:
					o["done"] = true
					lumini += 1
					ui.n = lumini
					ui.flash = 1.0
					Forme.sfx(self, "fiammella.wav", -4.0)
					hud.notice(tr("+1 LUMINO"))
					n.visible = false
		var top: float = y1 - float(o.get("tail", 0.0)) - (1.5 if o["kind"] == "massi" else 0.0)
		if top > 6.0:
			n.queue_free()
		else:
			keep.append(o)
	obs = keep


func _hit(msg: String) -> void:
	if hurt > 0.3:
		return
	burn += HIT_BURN
	hurt = 1.0
	Forme.sfx(self, "bruciatura.wav", -2.0)
	Forme.sfx(self, "ahia.wav", -6.0)
	hud.notice(msg)
	Pad.vibra(0.6, 0.8, 0.3)


func _on_mom_bad(_timeout: bool) -> void:
	sbagli += 1


func _time_up() -> void:
	# fine del pozzo: arriva Lucifero, ci passi in mezzo
	_begin_ending()
	ending_t = 0.0
	# niente sagoma provvisoria: le pene spariscono e lo schermo si sfoca fino al nero, poi il boss
	for o in obs:
		if is_instance_valid(o.n):
			o.n.queue_free()
	obs.clear()
	var lay := CanvasLayer.new()
	lay.layer = 95
	add_child(lay)
	sfoca = ColorRect.new()
	sfoca.set_anchors_preset(Control.PRESET_FULL_RECT)
	sfoca.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sh := Shader.new()
	sh.code = """shader_type canvas_item;
uniform sampler2D schermo : hint_screen_texture, filter_linear_mipmap;
uniform float k = 0.0;
void fragment() {
	vec3 c = textureLod(schermo, SCREEN_UV, k * 5.0).rgb;
	COLOR = vec4(c * (1.0 - k), 1.0);
}
"""
	var sm := ShaderMaterial.new()
	sm.shader = sh
	sfoca.material = sm
	lay.add_child(sfoca)


func _animate(delta: float) -> void:
	hurt = maxf(0.0, hurt - delta * 1.5)
	var speed := fall_speed if state == S.PLAY or state == S.ENDING else 4.0
	for s in segs:
		s.position.y += speed * delta
		if s.position.y > SEG_H:
			s.position.y -= SEG_H * SEG_N
	for e in embers:
		e.position.y += (speed + 3.0) * delta
		if e.position.y > 2.0:
			e.position = Vector3(rng.randf_range(-3, 3), -40.0, rng.randf_range(-3, 3))
	var shake := Vector3(sin(t * 47.0), 0, cos(t * 41.0)) * (0.06 * hurt + (0.03 if wind_t > 0.0 else 0.0))
	cam.position = Vector3(pos.x, 0.0, pos.y) + shake
	cam.rotation_degrees = Vector3(-90 + vel.y * 2.0, 0, -vel.x * 2.5)
	arms.rotation_degrees.z = sin(t * 5.0) * 4.0
	arms.position.y = sin(t * 7.0) * 0.015
	if env != null:
		env.adjustment_brightness = 1.0 + hurt * 0.5
	if ending_t >= 0.0:
		ending_t += delta
		# transizione al boss: sfocatura che si chiude nel nero
		if sfoca != null:
			var kk := clampf(ending_t / 1.4, 0.0, 1.0)
			(sfoca.material as ShaderMaterial).set_shader_parameter("k", kk * kk * (3.0 - 2.0 * kk))
		if ending_t > 1.8 and state == S.ENDING:
			state = S.OVER
			Commedia.salva({"lumini": lumini, "bruciature": int(burn), "sbagli": sbagli, "p_rimaste": 7, "tentativi": 3})
			if music != null:
				music.stop()
			get_tree().change_scene_to_file("res://lucifero3d.tscn")
