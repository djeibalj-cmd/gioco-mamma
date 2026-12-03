extends "res://livello_base.gd"
# LIVELLO 9: L'ESAME DI GUIDA (prima persona, al volante dell'auto della scuola guida)
# L'auto va avanti da sola. Tu sterzi e freni, l'esaminatore segna gli errori.
#   A / D (o frecce)   sterzi          S / SPAZIO   freni
#   I / O / P          rispondi alla mamma (in vivavoce)
# Semafori rossi, buche storiche, anatre, auto in doppia fila, auto contromano.
# Tre errori = bocciato.

const MOD_L := 30.0
const MODULES := 7
const ROAD_W := 3.5            # mezza carreggiata
const CRUISE := 10.5           # m/s
const MAX_ERR := 3
const DRIVER := Vector3(-0.36, 1.27, 0.17)

const EXAMINER := [
	"Ho bocciato anche tua madre. Nell'89.",
	"Mio nonno guidava meglio. Ed era cieco.",
	"Metta la freccia. Anche se non serve. Soprattutto se non serve.",
	"Lo sa che questa e' la mia ultima settimana prima della pensione? Non me la rovini.",
	"Se arriviamo vivi le offro un caffe'. Se no, lo offre lei al mio funerale.",
	"Ha mai visto 'Final Destination'? Ecco.",
	"Guidi come se avesse la mamma al telefono. Ah, ce l'ha.",
	"Io ho tre figli. Ancora, per il momento.",
	"Questa macchina ha visto cose. Non la faccia piangere.",
	"Respiri. Io non ci riesco, ma lei respiri.",
]


class Cruscotto extends Control:
	# in alto al centro: velocita' e errori (le X rosse dell'esaminatore)
	var speed := 0.0
	var errors := 0
	var t := 0.0
	var flash := 0.0
	var font_b: Font
	var font_m: Font

	func _process(delta: float) -> void:
		t += delta
		flash = maxf(0.0, flash - delta * 1.5)
		queue_redraw()

	func _draw() -> void:
		var r := Rect2(Vector2(452, 22), Vector2(376, 74))
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.04, 0.05, 0.07, 0.72).lerp(Color(0.7, 0.1, 0.1, 0.85), flash)
		sb.set_corner_radius_all(16)
		draw_style_box(sb, r)
		draw_string(font_b, r.position + Vector2(20, 50), "%d" % int(round(speed * 3.6)), HORIZONTAL_ALIGNMENT_LEFT, -1, 40, Color.WHITE)
		draw_string(font_m, r.position + Vector2(84, 50), "km/h", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(1, 1, 1, 0.6))
		draw_string(font_m, r.position + Vector2(160, 30), "ERRORI", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(1, 1, 1, 0.6))
		for i in 3:
			var c := r.position + Vector2(178 + i * 64, 50)
			if i < errors:
				draw_line(c + Vector2(-14, -14), c + Vector2(14, 14), Color(1, 0.25, 0.25), 7, true)
				draw_line(c + Vector2(-14, 14), c + Vector2(14, -14), Color(1, 0.25, 0.25), 7, true)
			else:
				draw_arc(c, 13, 0, TAU, 24, Color(1, 1, 1, 0.35), 3, true)


var car: Node3D
var cam: Camera3D
var wheel: Node3D
var dash_root: Node3D
var examiner_arm: Node3D
var examiner_head: Node3D
var dice: Node3D
var modules: Array[Node3D] = []
var obstacles: Array = []      # {kind, node, x, z, done, ...}
var cx := 1.75                 # posizione laterale dell'auto
var steer := 0.0
var speed := 0.0
var dist := 0.0
var next_spawn := 40.0
var errors := 0
var err_cool := 0.0
var bump := 0.0
var stopped_t := 0.0
var exam_t := 5.0
var exam_deck: Array = []
var dash: Cruscotto
var engine: AudioStreamPlayer
var spawn_deck: Array = []
var light_mats := {}


func _init() -> void:
	level_num = 9
	level_name = "L'ESAME DI GUIDA"
	level_time = 60.0
	next_scene = "res://eredita3d.tscn"
	music_file = "musica_patente.ogg"
	music_db = -14.0
	gap_min = 2.2
	gap_max = 3.6
	intro_text = "L'esame per la patente. L'esaminatore ha bocciato anche tua madre.\nE lei ti chiama in vivavoce. Ovviamente.\n\nA / D  oppure  ← →    sterzi\nS  oppure  SPAZIO    freni (l'auto accelera da sola)\nI / O / P    rispondi alla mamma\n\nSemafori, buche, anatre, auto in doppia fila. Tre errori: bocciato."
	win_text = "PROMOSSO! (per disperazione)\nL'esaminatore: \"Vada, prima che cambi idea.\"\nLa mamma: \"Bravo! Sabato mi porti al mercato.\""
	ansia_lose_text = "La mamma ha chiamato l'esaminatore.\nSono andati a prendersi un caffe' insieme.\nTu sei bocciato, ovviamente."
	mom_questions = [
		{"q": "Sei all'esame? Hai messo la cintura? E la canottiera?", "a": ["Sì, tutte e due", "Solo la canottiera", "La cintura mi stringe"], "good": 0},
		{"q": "L'esaminatore è il cugino della Pina, salutalo!", "a": ["Lo saluto dopo, mamma", "Mollo il volante e lo saluto", "La Pina chi?"], "good": 0},
		{"q": "Vai piano! Tuo zio Gino è morto così.", "a": ["Vado a 30, mamma", "Lo zio Gino è morto di vecchiaia", "Vado piano solo in discesa"], "good": 0},
		{"q": "Se ti bocciano non è colpa tua, è il sistema.", "a": ["Grazie mamma", "È colpa tua, mi stai chiamando", "Il sistema mi odia"], "good": 0},
		{"q": "Quando hai la patente mi porti al mercato il sabato?", "a": ["Ogni sabato, mamma", "Prendi il pullman", "Ti porto all'outlet"], "good": 0},
		{"q": "Tieni le mani a dieci e dieci!", "a": ["Dieci e dieci, mamma", "Una mano, l'altra regge il telefono", "Sono le dieci e dieci?"], "good": 0},
		{"q": "Tuo padre l'ha presa al settimo tentativo, eh.", "a": ["Io la prendo al primo", "Allora è genetico", "Papà guida??"], "good": 0},
		{"q": "Non guardare il telefono mentre guidi! E rispondimi!", "a": ["Sono in vivavoce, mamma", "Mi chiami tu!", "Ok, riattacco"], "good": 0},
		{"q": "Non graffiare la macchina che poi la paghiamo noi.", "a": ["Neanche un graffio, mamma", "Già graffiata", "È della scuola guida, chissene"], "good": 0},
	]


# ------------------------------------------------------------ scena

func _build_level() -> void:
	make_env({"ambient_light_energy": 0.6, "fog_enabled": true, "fog_light_color": Color(0.75, 0.82, 0.92), "fog_density": 0.006, "fog_aerial_perspective": 0.4}, {
		"sky_top_color": Color(0.3, 0.5, 0.85), "sky_horizon_color": Color(0.78, 0.86, 0.95),
		"ground_bottom_color": Color(0.3, 0.3, 0.32), "ground_horizon_color": Color(0.7, 0.75, 0.8), "sun_angle_max": 20.0})
	var sun := DirectionalLight3D.new()
	sun.transform.basis = Basis.looking_at(Vector3(-0.5, -0.7, -0.4).normalized(), Vector3.UP)
	Forme.put(sun, {"light_color": Color(1.0, 0.94, 0.84), "light_energy": 1.4, "shadow_enabled": true, "directional_shadow_max_distance": 60.0})
	add_child(sun)
	for i in MODULES:
		var m := _module(i)
		m.position.z = -float(i) * MOD_L
		add_child(m)
		modules.append(m)
	_build_car()


func _module(seed_i: int) -> Node3D:
	var m := Node3D.new()
	var asphalt := Forme.mat("asfalto", "asfalto", {"uv1_triplanar": true, "uv1_scale": Vector3(0.22, 0.22, 0.22), "roughness": 0.9})
	var walk := Forme.mat("marciapiede", "sampietrini", {"uv1_triplanar": true, "uv1_scale": Vector3(0.5, 0.5, 0.5)})
	var curb := Forme.mat("cordolo", "lastre", {"uv1_triplanar": true, "albedo_color": Color(0.8, 0.8, 0.78)})
	var paint := Forme.mat("vernice_strada", "", {"albedo_color": Color(0.95, 0.95, 0.92), "roughness": 0.6})
	Forme.mi(m, Forme.box(ROAD_W * 2.0, 0.1, MOD_L), asphalt, Vector3(0, -0.05, -MOD_L / 2.0))
	for sx in [-1.0, 1.0]:
		Forme.mi(m, Forme.box(2.6, 0.16, MOD_L), walk, Vector3(sx * (ROAD_W + 1.3), 0.03, -MOD_L / 2.0))
		Forme.mi(m, Forme.box(0.18, 0.18, MOD_L), curb, Vector3(sx * (ROAD_W + 0.09), 0.04, -MOD_L / 2.0))
		Forme.mi(m, Forme.box(0.12, 0.004, MOD_L), paint, Vector3(sx * (ROAD_W - 0.25), 0.002, -MOD_L / 2.0), Vector3.ZERO, Vector3.ONE, false)
	for k in 5:
		Forme.mi(m, Forme.box(0.13, 0.004, 3.0), paint, Vector3(0, 0.002, -3.0 - float(k) * 6.0), Vector3.ZERO, Vector3.ONE, false)
	# palazzi (colori dei condomini italiani), finestre con persiane, balconi
	var r := RandomNumberGenerator.new()
	r.seed = 1000 + seed_i
	var cols := [Color(0.95, 0.8, 0.55), Color(0.95, 0.68, 0.6), Color(0.92, 0.88, 0.75), Color(0.85, 0.6, 0.45), Color(0.98, 0.9, 0.6)]
	var shutter := Forme.mat("persiana_verde", "persiana", {"albedo_color": Color(0.35, 0.6, 0.4)})
	var glass := Forme.mat("vetro_scuro", "", {"albedo_color": Color(0.12, 0.15, 0.2), "roughness": 0.08, "metallic": 0.4})
	var rail := Forme.mat("ringhiera", "", {"albedo_color": Color(0.1, 0.1, 0.1), "metallic": 0.6, "roughness": 0.5})
	for sx in [-1.0, 1.0]:
		var z := 0.0
		while z < MOD_L - 1.0:
			var w := r.randf_range(8.0, 12.0)
			w = minf(w, MOD_L - z)
			var h := r.randf_range(9.0, 16.0)
			var c: Color = cols[r.randi() % cols.size()]
			var wm := Forme.mat("palazzo_%s" % c.to_html(), "intonaco", {"uv1_triplanar": true, "uv1_scale": Vector3(0.4, 0.4, 0.4), "albedo_color": c})
			var bx: float = sx * (ROAD_W + 2.6 + 4.0)
			Forme.mi(m, Forme.box(8.0, h, w - 0.3), wm, Vector3(bx, h / 2.0, -z - w / 2.0))
			var floors := int(h / 3.0)
			var nwin := int(w / 2.4)
			for fy in range(1, floors):
				for wx in nwin:
					var wz := -z - 1.2 - float(wx) * 2.4 - (w - float(nwin) * 2.4) / 2.0
					var wpos: Vector3 = Vector3(sx * (ROAD_W + 2.6 - 0.02), float(fy) * 3.0 + 0.4, wz)
					Forme.mi(m, Forme.box(0.05, 1.5, 0.95), glass, wpos, Vector3.ZERO, Vector3.ONE, false)
					if r.randf() < 0.6:
						Forme.mi(m, Forme.box(0.06, 1.55, 0.48), shutter, wpos + Vector3(-sx * 0.02, 0, -0.5), Vector3(0, sx * 35.0, 0), Vector3.ONE, false)
						Forme.mi(m, Forme.box(0.06, 1.55, 0.48), shutter, wpos + Vector3(-sx * 0.02, 0, 0.5), Vector3(0, -sx * 35.0, 0), Vector3.ONE, false)
					if fy == 1 and r.randf() < 0.5:
						Forme.mi(m, Forme.box(0.7, 0.08, 1.3), wm, wpos + Vector3(-sx * 0.35, -0.8, 0))
						Forme.mi(m, Forme.box(0.03, 0.8, 1.3), rail, wpos + Vector3(-sx * 0.68, -0.4, 0), Vector3.ZERO, Vector3.ONE, false)
			z += w
		# lampione
		var pole := Forme.mat("lampione", "", {"albedo_color": Color(0.18, 0.2, 0.2), "metallic": 0.7, "roughness": 0.4})
		Forme.mi(m, Forme.cyl(0.06, 0.08, 5.0, 10), pole, Vector3(sx * (ROAD_W + 0.5), 2.5, -8.0))
		Forme.mi(m, Forme.box(0.9, 0.08, 0.2), pole, Vector3(sx * (ROAD_W + 0.1), 5.0, -8.0))
		# alberello
		if r.randf() < 0.7:
			var bark := Forme.mat("tronco", "legno", {"albedo_color": Color(0.45, 0.35, 0.25)})
			var leaf := Forme.mat("chioma", "insalata", {"albedo_color": Color(0.45, 0.7, 0.35), "uv1_triplanar": true})
			var tz := -r.randf_range(14.0, 26.0)
			Forme.mi(m, Forme.cyl(0.1, 0.14, 2.4, 10), bark, Vector3(sx * (ROAD_W + 1.5), 1.2, tz))
			Forme.mi(m, Forme.sphere(1.3, 14), leaf, Vector3(sx * (ROAD_W + 1.5), 3.2, tz), Vector3.ZERO, Vector3(1, 1.15, 1))
	return m


func _build_car() -> void:
	car = Node3D.new()
	add_child(car)
	var plastic := Forme.mat("plastica_cruscotto", "", {"albedo_color": Color(0.2, 0.2, 0.21), "roughness": 0.75})
	var plastic2 := Forme.mat("plastica_grigia", "", {"albedo_color": Color(0.32, 0.32, 0.34), "roughness": 0.6})
	var body := Forme.mat("carrozzeria_scuola", "", {"albedo_color": Color(0.7, 0.1, 0.09), "metallic": 0.2, "roughness": 0.35, "clearcoat_enabled": true})
	var chrome := Forme.mat("cromo", "", {"albedo_color": Color(0.85, 0.85, 0.87), "metallic": 1.0, "roughness": 0.18})
	var glass_m := Forme.mat("parabrezza", "", {"albedo_color": Color(0.8, 0.9, 1.0, 0.08), "transparency": BaseMaterial3D.TRANSPARENCY_ALPHA, "roughness": 0.05, "metallic": 0.3})
	dash_root = Node3D.new()
	car.add_child(dash_root)
	# cruscotto, cofano, montanti, tetto
	Forme.mi(dash_root, Forme.box(1.6, 0.3, 0.55), plastic, Vector3(0, 0.88, -0.55))
	Forme.mi(dash_root, Forme.box(1.6, 0.08, 0.35), plastic, Vector3(0, 1.03, -0.45), Vector3(-12, 0, 0))
	Forme.mi(dash_root, Forme.box(0.5, 0.12, 0.08), plastic2, Vector3(-0.36, 1.05, -0.36), Vector3(-30, 0, 0))
	Forme.mi(dash_root, Forme.box(1.7, 0.06, 1.6), body, Vector3(0, 0.95, -1.55), Vector3(4, 0, 0))
	for sx in [-1.0, 1.0]:
		Forme.mi(dash_root, Forme.box(0.09, 0.9, 0.1), plastic, Vector3(sx * 0.76, 1.42, -0.55), Vector3(-30, 0, sx * -6.0))
		Forme.mi(dash_root, Forme.box(0.06, 0.5, 1.2), plastic2, Vector3(sx * 0.82, 1.0, 0.1))
	Forme.mi(dash_root, Forme.box(1.6, 0.06, 1.2), plastic2, Vector3(0, 1.82, 0.05))
	Forme.mi(dash_root, Forme.quad(1.5, 0.95), glass_m, Vector3(0, 1.4, -0.58), Vector3(-60, 0, 0), Vector3.ONE, false)
	# contachilometri
	var dial := Forme.mat("quadrante_auto", "", {"albedo_color": Color(0.05, 0.05, 0.06), "emission_enabled": true, "emission": Color(0.2, 0.5, 1.0), "emission_energy_multiplier": 0.6})
	for sx in [-0.08, 0.08]:
		Forme.mi(dash_root, Forme.cyl(0.06, 0.06, 0.01, 20), dial, Vector3(-0.36 + sx, 1.04, -0.39), Vector3(60, 0, 0))
	# specchietto con i dadi di peluche
	Forme.mi(dash_root, Forme.box(0.26, 0.08, 0.03), plastic, Vector3(0, 1.72, -0.42), Vector3(-8, 0, 0))
	Forme.mi(dash_root, Forme.box(0.24, 0.065, 0.01), chrome, Vector3(0, 1.72, -0.4), Vector3(-8, 0, 0))
	dice = Node3D.new()
	dice.position = Vector3(0, 1.67, -0.42)
	dash_root.add_child(dice)
	var fuzz := Forme.mat("dadi_peluche", "pile", {"albedo_color": Color(0.95, 0.2, 0.55)})
	var dot := Forme.mat("puntini_dadi", "", {"albedo_color": Color(0.05, 0.05, 0.05)})
	for k in 2:
		Forme.mi(dice, Forme.cyl(0.002, 0.002, 0.14, 4), dot, Vector3(-0.02 + k * 0.04, -0.07, 0))
		Forme.mi(dice, Forme.box(0.05, 0.05, 0.05), fuzz, Vector3(-0.02 + k * 0.045, -0.16 - k * 0.02, 0), Vector3(20 * k, 30, 10))
	# cartello "SCUOLA GUIDA" sul cruscotto (lo legge solo chi ti segue, ma fa ridere lo stesso)
	var sg := Label3D.new()
	Forme.put(sg, {"text": "SCUOLA GUIDA  -  DOPPI COMANDI", "font_size": 26, "pixel_size": 0.0016, "modulate": Color(0.9, 0.9, 0.9, 0.85), "outline_size": 0, "shaded": true})
	sg.position = Vector3(0.35, 1.075, -0.4)
	sg.rotation_degrees = Vector3(-70, 0, 0)
	dash_root.add_child(sg)
	# volante con le mani a dieci e dieci (come dice la mamma)
	wheel = Node3D.new()
	wheel.position = Vector3(-0.36, 1.0, -0.27)
	wheel.rotation_degrees = Vector3(62, 0, 0)
	dash_root.add_child(wheel)
	var rim := TorusMesh.new()
	rim.inner_radius = 0.165
	rim.outer_radius = 0.195
	rim.rings = 48
	Forme.mi(wheel, rim, plastic)
	Forme.mi(wheel, Forme.cyl(0.055, 0.06, 0.04, 24), plastic)
	Forme.mi(wheel, Forme.cyl(0.018, 0.018, 0.005, 16), chrome, Vector3(0, 0.022, 0))
	for a in [0.0, 120.0, 240.0]:
		Forme.mi(wheel, Forme.box(0.03, 0.012, 0.17), plastic, Vector3(sin(deg_to_rad(a)) * 0.09, 0, cos(deg_to_rad(a)) * 0.09), Vector3(0, a, 0))
	var skin := Forme.mat("pelle_umana", "pelle_umana", {"subsurf_scatter_enabled": true, "subsurf_scatter_strength": 0.35, "subsurf_scatter_skin_mode": true})
	var sleeve := Forme.mat("felpa_patente", "pile", {"albedo_color": Color(0.25, 0.35, 0.6), "uv1_scale": Vector3(3, 3, 3)})
	for sx in [-1.0, 1.0]:
		var hp := Vector3(sx * 0.155, 0.012, -0.09)
		# pugno chiuso sul volante: dorso della mano, nocche, pollice
		var dd := Vector3(hp.x, 0, hp.z).normalized()
		var hand := Node3D.new()
		hand.basis = Basis(Vector3(-dd.z, 0, dd.x), Vector3.UP, -dd)
		hand.position = hp
		wheel.add_child(hand)
		Forme.mi(hand, Forme.sphere(1.0, 16), skin, Vector3(0, 0.024, 0.012), Vector3.ZERO, Vector3(0.048, 0.022, 0.042))
		for k in 4:
			var fxk: float = -0.03 + float(k) * 0.02
			Forme.mi(hand, Forme.sphere(1.0, 10), skin, Vector3(fxk, 0.014, -0.022), Vector3.ZERO, Vector3(0.012, 0.014, 0.016))
			Forme.mi(hand, Forme.sphere(1.0, 10), skin, Vector3(fxk, -0.012, -0.03), Vector3.ZERO, Vector3(0.011, 0.012, 0.014))
		Forme.mi(hand, Forme.capsule(0.012, 0.06), skin, Vector3(sx * -0.012, 0.02, 0.04), Vector3(0, 0, 90), Vector3.ONE)
		var arm := Forme.mi(wheel, Forme.capsule(0.045, 0.5), sleeve, hp + Vector3(sx * 0.08, -0.12, 0.22), Vector3(-60, 0, sx * 20.0))
		arm.scale = Vector3(1, 1, 1)
	# l'esaminatore, sul sedile del passeggero
	var ex := Node3D.new()
	ex.position = Vector3(0.42, 0.55, 0.12)
	car.add_child(ex)
	var suit := Forme.mat("giacca_esaminatore", "velluto", {"albedo_color": Color(0.3, 0.27, 0.22)})
	var shirt := Forme.mat("camicia_persona", "camicia", {})
	Forme.mi(ex, Forme.capsule(0.22, 0.75), suit, Vector3(0, 0.45, 0), Vector3.ZERO, Vector3(1.1, 1, 0.8))
	Forme.mi(ex, Forme.box(0.12, 0.25, 0.02), shirt, Vector3(0, 0.62, -0.17))
	examiner_head = Node3D.new()
	examiner_head.position = Vector3(0, 0.98, 0)
	ex.add_child(examiner_head)
	Forme.mi(examiner_head, Forme.sphere(1.0, 18), skin, Vector3.ZERO, Vector3.ZERO, Vector3(0.1, 0.12, 0.11))
	var grey := Forme.mat("capelli_grigi", "capelli", {"albedo_color": Color(0.7, 0.7, 0.72)})
	Forme.mi(examiner_head, Forme.sphere(1.0, 16), grey, Vector3(0, -0.01, 0.03), Vector3.ZERO, Vector3(0.105, 0.09, 0.1))
	Forme.mi(examiner_head, Forme.sphere(0.03, 10), skin, Vector3(0, -0.01, -0.11))
	var tash := Forme.mat("baffi_esaminatore", "capelli", {"albedo_color": Color(0.55, 0.55, 0.57)})
	Forme.mi(examiner_head, Forme.sphere(1.0, 10), tash, Vector3(0, -0.05, -0.1), Vector3.ZERO, Vector3(0.05, 0.015, 0.02))
	var gl := Forme.mat("occhiali", "", {"albedo_color": Color(0.05, 0.05, 0.05), "metallic": 0.5})
	for sx in [-1.0, 1.0]:
		var tor := TorusMesh.new()
		tor.inner_radius = 0.022
		tor.outer_radius = 0.03
		Forme.mi(examiner_head, tor, gl, Vector3(sx * 0.04, 0.02, -0.1), Vector3(90, 0, 0))
	examiner_arm = Node3D.new()
	examiner_arm.position = Vector3(-0.12, 0.62, -0.1)
	ex.add_child(examiner_arm)
	Forme.mi(examiner_arm, Forme.capsule(0.05, 0.4), suit, Vector3(0, -0.1, -0.12), Vector3(-70, 0, 0))
	var clip := Forme.mat("cartellina_esame", "cartellina", {})
	Forme.mi(examiner_arm, Forme.box(0.24, 0.01, 0.32), clip, Vector3(-0.05, -0.12, -0.3), Vector3(-15, 0, 0))
	var pen := Forme.mat("penna_rossa", "", {"albedo_color": Color(0.85, 0.1, 0.1), "roughness": 0.3})
	Forme.mi(examiner_arm, Forme.cyl(0.006, 0.006, 0.13, 8), pen, Vector3(0.04, -0.08, -0.3), Vector3(0, 0, 70))
	# camera del guidatore
	cam = make_camera(68.0, 160.0)
	cam.position = DRIVER
	cam.rotation_degrees = Vector3(-4, 0, 0)
	car.add_child(cam)
	var inside := OmniLight3D.new()
	inside.position = Vector3(0, 1.5, 0)
	Forme.put(inside, {"light_color": Color(1, 0.95, 0.9), "light_energy": 0.4, "omni_range": 2.0, "shadow_enabled": false})
	car.add_child(inside)


# ------------------------------------------------------------ ostacoli

func _spawn() -> void:
	if spawn_deck.is_empty():
		spawn_deck = ["semaforo", "buca", "buca", "anatre", "doppiafila", "contromano", "monopattino", "semaforo", "buca", "contromano"]
		spawn_deck.shuffle()
	var kind: String = spawn_deck.pop_back()
	var z := car.position.z - 95.0
	var o := {"kind": kind, "z": z, "x": 0.0, "done": false, "t": 0.0}
	var n := Node3D.new()
	add_child(n)
	o["node"] = n
	match kind:
		"semaforo":
			o["x"] = 0.0
			o["phase"] = 0       # 0 verde, 1 giallo, 2 rosso, 3 verde di nuovo
			o["red_t"] = 0.0
			var pole := Forme.mat("palo_semaforo", "", {"albedo_color": Color(0.15, 0.17, 0.15), "metallic": 0.6, "roughness": 0.5})
			var paint := Forme.mat("vernice_strada", "", {})
			Forme.mi(n, Forme.cyl(0.07, 0.08, 3.4, 10), pole, Vector3(ROAD_W + 0.4, 1.7, 0))
			Forme.mi(n, Forme.box(0.34, 0.95, 0.3), pole, Vector3(ROAD_W + 0.4, 3.6, 0))
			var lights: Array = []
			for k in 3:
				var col: Color = [Color(1, 0.15, 0.1), Color(1, 0.75, 0.1), Color(0.2, 1.0, 0.35)][k]
				var lm := StandardMaterial3D.new()
				lm.albedo_color = col * 0.25
				lm.emission_enabled = true
				lm.emission = col
				lm.emission_energy_multiplier = 0.05
				Forme.mi(n, Forme.sphere(0.1, 12), lm, Vector3(ROAD_W + 0.4, 3.9 - k * 0.3, 0.16), Vector3.ZERO, Vector3.ONE, false)
				lights.append(lm)
			o["lights"] = lights
			Forme.mi(n, Forme.box(ROAD_W, 0.004, 0.4), paint, Vector3(ROAD_W / 2.0, 0.003, 0.3), Vector3.ZERO, Vector3.ONE, false)
			_set_light(o, 0)
		"buca":
			o["x"] = [1.75, 1.75, 0.6, 2.6][rng.randi() % 4]
			var hole := Forme.mat("buca", "asfalto", {"albedo_color": Color(0.25, 0.24, 0.24), "uv1_scale": Vector3(0.5, 0.5, 0.5)})
			var water := Forme.mat("acqua_buca", "", {"albedo_color": Color(0.3, 0.32, 0.3), "roughness": 0.02, "metallic": 0.3})
			Forme.mi(n, Forme.cyl(0.75, 0.6, 0.06, 20), hole, Vector3(o["x"], 0.0, 0), Vector3.ZERO, Vector3(1, 1, 0.7), false)
			Forme.mi(n, Forme.cyl(0.55, 0.55, 0.01, 20), water, Vector3(o["x"], 0.02, 0), Vector3.ZERO, Vector3(1, 1, 0.7), false)
			# cartello: la buca e' un bene storico
			var wood := Forme.mat("cartello_buca", "", {"albedo_color": Color(1, 1, 1)})
			var leg := Forme.mat("palo_semaforo", "", {})
			Forme.mi(n, Forme.cyl(0.03, 0.03, 1.6, 8), leg, Vector3(ROAD_W + 0.6, 0.8, 0))
			Forme.mi(n, Forme.box(1.3, 0.75, 0.03), wood, Vector3(ROAD_W + 0.6, 1.8, 0.0))
			var l := Label3D.new()
			Forme.put(l, {"text": ["BUCA PROTETTA\nDALLA SOPRINTENDENZA\n(ANNO 1987)", "BUCA STORICA\nNON TOCCARE", "LAVORI IN CORSO\nDAL 2004", "QUI SORGERA'\nLA NUOVA BUCA"][rng.randi() % 4],
				"font_size": 30, "pixel_size": 0.0032, "modulate": Color(0.7, 0.1, 0.1), "outline_size": 0, "shaded": true})
			l.position = Vector3(ROAD_W + 0.6, 1.8, 0.02)
			n.add_child(l)
		"anatre":
			o["x"] = ROAD_W + 0.4
			var duck := Forme.mat("anatra", "pile", {"albedo_color": Color(1.0, 0.85, 0.2)})
			var beak := Forme.mat("aquila_becco", "", {"albedo_color": Color(1.0, 0.5, 0.1)})
			var ducks: Array = []
			for k in 5:
				var d := Node3D.new()
				n.add_child(d)
				var s := 1.0 if k == 0 else 0.6
				Forme.mi(d, Forme.sphere(1.0, 12), duck, Vector3(0, 0.15 * s, 0), Vector3.ZERO, Vector3(0.18, 0.13, 0.12) * s)
				Forme.mi(d, Forme.sphere(0.08 * s, 10), duck, Vector3(-0.15 * s, 0.3 * s, 0))
				Forme.mi(d, Forme.box(0.08 * s, 0.025 * s, 0.06 * s), beak, Vector3(-0.24 * s, 0.29 * s, 0))
				d.position = Vector3(ROAD_W + 0.4 + float(k) * 0.55, 0, 0)
				ducks.append(d)
			o["ducks"] = ducks
			# strisce pedonali
			var paint := Forme.mat("vernice_strada", "", {})
			for k in 7:
				Forme.mi(n, Forme.box(0.5, 0.004, 2.4), paint, Vector3(-ROAD_W + 0.5 + k * 1.0, 0.003, 0), Vector3.ZERO, Vector3.ONE, false)
		"doppiafila":
			o["x"] = 1.75
			_parked_car(n, Vector3(1.75, 0, 0), Color(0.08, 0.08, 0.09), true)
		"contromano":
			o["x"] = -1.75
			_parked_car(n, Vector3(-1.75, 0, 0), [Color(0.8, 0.1, 0.1), Color(0.1, 0.3, 0.8), Color(0.95, 0.95, 0.95)][rng.randi() % 3], false)
			(n.get_child(0) as Node3D).rotation.y = PI
		"monopattino":
			o["x"] = 2.3
			var guy := Node3D.new()
			n.add_child(guy)
			var hood := Forme.mat("felpa_monopattino", "pile", {"albedo_color": Color(0.1, 0.6, 0.3)})
			var skin := Forme.mat("pelle_persona", "pelle_umana", {})
			Forme.mi(guy, Forme.box(0.15, 0.05, 0.9), Forme.mat("nero_lucido", "", {}), Vector3(0, 0.1, 0))
			Forme.mi(guy, Forme.cyl(0.02, 0.02, 1.0, 8), Forme.mat("cromo", "", {}), Vector3(0, 0.6, -0.4))
			Forme.mi(guy, Forme.capsule(0.18, 0.9), hood, Vector3(0, 1.1, 0))
			Forme.mi(guy, Forme.capsule(0.08, 0.8), Forme.mat("pantaloni", "", {}), Vector3(0, 0.5, 0))
			Forme.mi(guy, Forme.sphere(0.11, 14), skin, Vector3(0, 1.7, 0))
			var l := Label3D.new()
			Forme.put(l, {"text": "STO ANDANDO A 40\nIN CONTROMANO\nCON LE CUFFIE", "font_size": 26, "pixel_size": 0.003, "modulate": Color(1, 1, 0.6), "outline_size": 8, "billboard": BaseMaterial3D.BILLBOARD_ENABLED})
			l.position = Vector3(0, 2.3, 0)
			guy.add_child(l)
			o["guy"] = guy
	n.position.z = z
	if kind != "contromano":
		n.position.x = 0.0
	obstacles.append(o)


func _parked_car(n: Node3D, p: Vector3, col: Color, hazard: bool) -> void:
	var paint := Forme.mat("auto_%s" % col.to_html(), "", {"albedo_color": col, "metallic": 0.6, "roughness": 0.25, "clearcoat_enabled": true, "clearcoat": 1.0})
	var glass := Forme.mat("vetro_scuro", "", {})
	var tyre := Forme.mat("gomma", "", {"albedo_color": Color(0.05, 0.05, 0.05), "roughness": 0.8})
	var c := Node3D.new()
	c.position = p
	n.add_child(c)
	Forme.mi(c, Forme.box(1.8, 0.7, 4.3), paint, Vector3(0, 0.6, 0))
	Forme.mi(c, Forme.box(1.6, 0.55, 2.2), glass, Vector3(0, 1.2, 0.2))
	Forme.mi(c, Forme.box(1.62, 0.08, 2.0), paint, Vector3(0, 1.5, 0.2))
	for sx in [-0.85, 0.85]:
		for sz in [-1.35, 1.35]:
			Forme.mi(c, Forme.cyl(0.32, 0.32, 0.22, 16), tyre, Vector3(sx, 0.32, sz), Vector3(0, 0, 90))
	var lm := StandardMaterial3D.new()
	lm.albedo_color = Color(1.0, 0.6, 0.1)
	lm.emission_enabled = true
	lm.emission = Color(1.0, 0.55, 0.1)
	lm.emission_energy_multiplier = 3.0 if hazard else 0.0
	for sx in [-0.7, 0.7]:
		Forme.mi(c, Forme.box(0.3, 0.12, 0.04), lm, Vector3(sx, 0.75, 2.16), Vector3.ZERO, Vector3.ONE, false)
	var head := Forme.mat("fari", "", {"albedo_color": Color(1, 1, 0.9), "emission_enabled": true, "emission": Color(1, 1, 0.85), "emission_energy_multiplier": 2.0})
	for sx in [-0.65, 0.65]:
		Forme.mi(c, Forme.box(0.35, 0.14, 0.04), head, Vector3(sx, 0.72, -2.16), Vector3.ZERO, Vector3.ONE, false)
	if hazard:
		c.set_meta("hazard", lm)
		var l := Label3D.new()
		Forme.put(l, {"text": "TORNO SUBITO\n(UN CAFFE')", "font_size": 30, "pixel_size": 0.004, "modulate": Color(1, 1, 1), "outline_size": 10, "billboard": BaseMaterial3D.BILLBOARD_ENABLED})
		l.position = Vector3(0, 2.3, 0)
		c.add_child(l)


func _set_light(o: Dictionary, phase: int) -> void:
	o["phase"] = phase
	var lights: Array = o["lights"]
	var on := 2 if phase == 0 or phase == 3 else (1 if phase == 1 else 0)
	for k in 3:
		(lights[k] as StandardMaterial3D).emission_energy_multiplier = 6.0 if k == on else 0.05


func _error(txt: String, line: String) -> void:
	if err_cool > 0.0 or state != S.PLAY:
		return
	err_cool = 1.4
	errors += 1
	print("ERRORE ", txt, " t=", snappedf(t_play, 0.1))
	dash.errors = errors
	dash.flash = 1.0
	bump = 1.0
	examiner_arm.rotation.x = -0.4
	Forme.sfx(self, "errore_esame.wav", -2.0)
	hud.notice("ERRORE: " + txt)
	hud.say("Esaminatore", line, Color(0.8, 0.9, 1.0))
	if errors >= MAX_ERR:
		_begin_ending()
		get_tree().create_timer(1.2, false).timeout.connect(func(): _finish(false, "BOCCIATO.\nL'esaminatore ha strappato il foglio rosa\ne se l'e' mangiato. Davanti a te."))


func _update_obstacles(delta: float) -> void:
	var zc := car.position.z
	for o in obstacles:
		var n: Node3D = o["node"]
		var dz: float = zc - float(o["z"])     # > 0: l'ostacolo e' davanti
		o["t"] = float(o["t"]) + delta
		match str(o["kind"]):
			"semaforo":
				var ph := int(o["phase"])
				if ph == 0 and dz < 34.0:
					_set_light(o, 1)
					Forme.sfx(self, "tic.wav", -10.0, 0.8)
				elif ph == 1 and dz < 26.0:
					_set_light(o, 2)
					o["red_t"] = 0.0
				elif ph == 2:
					o["red_t"] = float(o["red_t"]) + delta
					if float(o["red_t"]) > 4.0 and speed < 1.0 or float(o["red_t"]) > 7.0:
						_set_light(o, 3)
				if not o["done"] and dz < -0.2:
					o["done"] = true
					if int(o["phase"]) == 2:
						_error("PASSATO COL ROSSO", "Rosso. Si chiama ROSSO. Come il mio foglio.")
			"buca":
				if not o["done"] and dz < 0.4:
					o["done"] = true
					if absf(cx - float(o["x"])) < 1.15:
						_error("BUCA PRESA IN PIENO", "Ha distrutto un monumento nazionale.")
			"anatre":
				# attraversano quando ti avvicini
				var ducks: Array = o["ducks"]
				if dz < 38.0:
					for d in ducks:
						var dn: Node3D = d
						dn.position.x -= delta * 1.3
						dn.position.y = absf(sin(o["t"] * 9.0 + dn.position.x)) * 0.03
				var dx: float = (ducks[0] as Node3D).position.x
				var last_x: float = (ducks[ducks.size() - 1] as Node3D).position.x
				if not o["done"] and dz < 0.6:
					o["done"] = true
					if last_x < cx + 1.1 and dx > cx - 1.1:
						_error("ANATRE INVESTITE", "Le anatre faranno ricorso al TAR.")
						Forme.sfx(self, "quack.wav", 0.0)
				if dz < 40.0 and dz > 0.0 and o["t"] > 0.0 and not o.has("q"):
					o["q"] = true
					Forme.sfx(self, "quack.wav", -6.0)
			"doppiafila":
				var hz: StandardMaterial3D = n.get_child(0).get_meta("hazard")
				hz.emission_energy_multiplier = 3.0 if fmod(t, 0.8) < 0.4 else 0.0
				if not o["done"] and dz < 2.2 and dz > -2.2 and cx > 0.55:
					o["done"] = true
					_error("TAMPONAMENTO", "Complimenti. Ha tamponato l'unica auto ferma.")
			"contromano":
				o["z"] = float(o["z"]) + delta * 9.0
				n.position.z = float(o["z"])
				if not o["done"] and absf(dz) < 2.3 and cx < -0.35:
					o["done"] = true
					_error("FRONTALE SFIORATO", "Ho visto mia madre. E sono orfano da 40 anni.")
			"monopattino":
				o["z"] = float(o["z"]) - delta * 4.5
				var guy: Node3D = o["guy"]
				o["x"] = 2.3 + sin(float(o["t"]) * 1.6) * 0.9
				guy.position.x = float(o["x"])
				guy.position.z = 0.0
				n.position.z = float(o["z"])
				if not o["done"] and absf(dz) < 1.4 and absf(cx - float(o["x"])) < 1.1:
					o["done"] = true
					_error("MONOPATTINO URTATO", "Lo ha urtato. Ora le fa causa. E vince.")
	# via quelli passati
	for i in range(obstacles.size() - 1, -1, -1):
		var o: Dictionary = obstacles[i]
		if float(o["z"]) > zc + 12.0:
			(o["node"] as Node3D).queue_free()
			obstacles.remove_at(i)


func _red_ahead() -> float:
	# distanza dal prossimo semaforo rosso (per frenare da soli no: ma per sapere dove fermarsi)
	for o in obstacles:
		if o["kind"] == "semaforo" and int(o["phase"]) == 2:
			var dz: float = car.position.z - float(o["z"])
			if dz > -0.5:
				return dz
	return 999.0


# ------------------------------------------------------------ HUD e partita

func _after_hud() -> void:
	var lay := CanvasLayer.new()
	lay.layer = 4
	add_child(lay)
	dash = Cruscotto.new()
	dash.size = Vector2(1280, 720)
	dash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dash.font_b = load("res://assets/font/Poppins-Bold.ttf")
	dash.font_m = load("res://assets/font/Poppins-Medium.ttf")
	lay.add_child(dash)
	engine = Forme.player(self, "motore.ogg", -16.0, true)
	engine.play()


func _on_start() -> void:
	speed = 4.0
	hud.say("Esaminatore", "Prego, parta. E che Dio ce la mandi buona.", Color(0.8, 0.9, 1.0))


func _on_mom_bad(_timeout: bool) -> void:
	steer += (1.0 if rng.randf() < 0.5 else -1.0) * 0.9
	hud.notice("LA MAMMA TI DISTRAE!")


func _update_level(delta: float, diff: float) -> void:
	err_cool = maxf(0.0, err_cool - delta)
	var dir := 0.0
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
		dir -= 1.0
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
		dir += 1.0
	var brake := Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_SPACE) or Input.is_key_pressed(KEY_DOWN)
	steer = move_toward(steer, dir, delta * 4.0)
	var target := CRUISE + diff * 3.0
	if brake:
		speed = maxf(0.0, speed - 10.0 * delta)
	else:
		speed = move_toward(speed, target, 3.0 * delta)
	cx += steer * 3.4 * delta * clampf(speed / 6.0, 0.25, 1.0)
	cx = clampf(cx, -ROAD_W + 0.55, ROAD_W - 0.55)
	if absf(cx) >= ROAD_W - 0.56:
		_error("MARCIAPIEDE", "Il marciapiede e' per i pedoni. Lo dice la parola.")
	dist += speed * delta
	car.position = Vector3(cx, bump * 0.02 * sin(t * 40.0), -dist)
	# moduli della citta' che si ripetono
	for m in modules:
		if m.position.z > car.position.z + MOD_L:
			m.position.z -= float(MODULES) * MOD_L
	# ostacoli
	if dist > next_spawn:
		_spawn()
		next_spawn = dist + rng.randf_range(20.0, 30.0) - diff * 6.0
	_update_obstacles(delta)
	# l'esaminatore commenta
	exam_t -= delta
	if exam_t <= 0.0:
		if exam_deck.is_empty():
			exam_deck = EXAMINER.duplicate()
			exam_deck.shuffle()
		hud.say("Esaminatore", str(exam_deck.pop_back()), Color(0.8, 0.9, 1.0))
		exam_t = rng.randf_range(6.0, 9.0)
	# fermo senza motivo: l'esaminatore si spazientisce
	if speed < 1.0 and _red_ahead() > 30.0:
		stopped_t += delta
		if stopped_t > 3.0:
			stopped_t = -2.0
			hud.say("Esaminatore", "Si muova. Non siamo in fila alle Poste.", Color(0.8, 0.9, 1.0))
	else:
		stopped_t = 0.0
	dash.speed = speed
	hud.set_stress(maxf(ansia / 100.0, float(errors) / 3.0 * 0.6))


func _animate(delta: float) -> void:
	bump = maxf(0.0, bump - delta * 2.0)
	if engine != null:
		engine.pitch_scale = 0.7 + speed / 14.0
	wheel.rotation.y = -steer * 1.2
	dice.rotation.z = sin(t * 2.0) * 0.1 - steer * 0.3
	dice.rotation.x = clampf(-speed * 0.01, -0.3, 0.3)
	examiner_arm.rotation.x = lerpf(examiner_arm.rotation.x, 0.0, minf(1.0, delta * 2.0))
	examiner_head.rotation.y = sin(t * 0.5) * 0.25 + (0.6 if errors > 0 and err_cool > 0.5 else 0.0)
	cam.rotation = Vector3(deg_to_rad(-4.0) + sin(t * 30.0) * bump * 0.01, -steer * 0.06, -steer * 0.015)
	if state == S.INTRO:
		car.position = Vector3(cx, 0, -dist)
