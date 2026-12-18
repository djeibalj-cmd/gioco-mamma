extends "res://livello_base.gd"
# LIVELLO 9: L'ESAME DI GUIDA (prima persona, al volante dell'auto della scuola guida)
# L'auto va avanti da sola. Tu sterzi e freni, l'esaminatore segna gli errori.
#   A / D (o frecce)   sterzi          S / SPAZIO   freni
#   I / O / P          rispondi alla mamma (in vivavoce)
# Semafori rossi, buche storiche, anatre, auto in doppia fila, auto contromano.
# Tre errori = bocciato.

const Auto3D := preload("res://auto3d.gd")
const Arredo := preload("res://arredo3d.gd")
const Ragazza := preload("res://ragazza.gd")
const GD := preload("res://giulia_dati.gd")
const A := preload("res://anatomia.gd")
const Pub := preload("res://pub_asset.gd")

const MOD_L := 30.0
const MODULES := 7
const ROAD_W := 3.5            # mezza carreggiata
const CRUISE := 11.5           # m/s (era 10.5)
const MAX_ERR := 3
const DRIVER := Vector3(-0.36, 1.2, 0.32)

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
		draw_string(font_m, r.position + Vector2(160, 30), tr("ERRORI"), HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(1, 1, 1, 0.6))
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
var wheel_pivot: Node3D
var needles: Array = []
var hands: Array = []
var arms: Array = []
var examiner: Node3D
var clipboard: Node3D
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
var cam_yaw := 0.0
var look_ex := 0.0             # >0: giri la testa verso l'esaminatore


func _init() -> void:
	level_num = 9
	level_name = "L'ESAME DI GUIDA"
	level_time = 60.0
	next_scene = "res://eredita3d.tscn"
	music_file = "musica_patente.ogg"
	music_db = -14.0
	gap_min = 1.8
	gap_max = 3.0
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
	make_env({"ambient_light_energy": 0.38, "adjustment_contrast": 1.12, "fog_enabled": true, "fog_light_color": Color(0.75, 0.82, 0.92), "fog_density": 0.006, "fog_aerial_perspective": 0.4}, {
		"sky_top_color": Color(0.3, 0.5, 0.85), "sky_horizon_color": Color(0.78, 0.86, 0.95),
		"ground_bottom_color": Color(0.3, 0.3, 0.32), "ground_horizon_color": Color(0.7, 0.75, 0.8), "sun_angle_max": 20.0})
	var sun := DirectionalLight3D.new()
	sun.transform.basis = Basis.looking_at(Vector3(-0.5, -0.7, -0.4).normalized(), Vector3.UP)
	Forme.put(sun, {"light_color": Color(1.0, 0.92, 0.8), "light_energy": 1.9, "shadow_enabled": true, "directional_shadow_max_distance": 60.0, "light_angular_distance": 0.5, "shadow_blur": 1.2})
	add_child(sun)
	for i in MODULES:
		var m := _module(i)
		m.position.z = -float(i) * MOD_L
		add_child(m)
		modules.append(m)
	_build_car()


func _module(seed_i: int) -> Node3D:
	var m := Node3D.new()
	var asphalt: Material = Forme.mat("asfalto", "asfalto", {"uv1_triplanar": true, "uv1_scale": Vector3(0.22, 0.22, 0.22), "roughness": 0.9})
	var walk: Material = Forme.mat("marciapiede", "sampietrini", {"uv1_triplanar": true, "uv1_scale": Vector3(0.5, 0.5, 0.5)})
	# asfalto e sampietrini veri (Poly Haven, CC0, vedi CREDITI_ASSET.md): se mancano restano quelli di prima
	var av := Pub.mat_ph("asphalt_02", {"uv1_triplanar": true, "uv1_scale": Vector3(0.25, 0.25, 0.25)}, Pub.CC0)
	if av != null:
		asphalt = av
	var sv := Pub.mat_ph("square_cobblestone", {"uv1_triplanar": true, "uv1_scale": Vector3(0.5, 0.5, 0.5), "albedo_color": Color(0.8, 0.8, 0.82)}, Pub.CC0)
	if sv != null:
		walk = sv
	var curb := Forme.mat("cordolo", "lastre", {"uv1_triplanar": true, "albedo_color": Color(0.8, 0.8, 0.78)})
	var paint := Forme.mat("vernice_strada", "", {"albedo_color": Color(0.95, 0.95, 0.92), "roughness": 0.6})
	Forme.mi(m, Forme.box(ROAD_W * 2.0, 0.1, MOD_L), asphalt, Vector3(0, -0.05, -MOD_L / 2.0))
	for sx in [-1.0, 1.0]:
		Forme.mi(m, Forme.box(2.6, 0.16, MOD_L), walk, Vector3(sx * (ROAD_W + 1.3), 0.03, -MOD_L / 2.0))
		Forme.mi(m, Forme.box(0.18, 0.18, MOD_L), curb, Vector3(sx * (ROAD_W + 0.09), 0.04, -MOD_L / 2.0))
		Forme.mi(m, Forme.box(0.12, 0.004, MOD_L), paint, Vector3(sx * (ROAD_W - 0.25), 0.002, -MOD_L / 2.0), Vector3.ZERO, Vector3.ONE, false)
	for k in 5:
		Forme.mi(m, Forme.box(0.13, 0.004, 3.0), paint, Vector3(0, 0.002, -3.0 - float(k) * 6.0), Vector3.ZERO, Vector3.ONE, false)
	# palazzi italiani: negozio al piano terra, finestre con cornici, persiane, balconi, condizionatori
	var r := RandomNumberGenerator.new()
	r.seed = 1000 + seed_i
	for sx in [-1.0, 1.0]:
		var z := 0.0
		while z < MOD_L - 1.0:
			var w := minf(r.randf_range(8.0, 12.0), MOD_L - z)
			if w < 4.0:
				break
			Arredo.building(m, sx * (ROAD_W + 2.6), sx, -z, w, r)
			z += w
		Arredo.street_lamp(m, Vector3(sx * (ROAD_W + 0.45), 0.1, -8.0 - 15.0 * float(seed_i % 2)), -sx)
		# alberi nelle aiuole del marciapiede
		for k in 2:
			if r.randf() < 0.75:
				var tz := -4.5 - float(k) * 15.0 - r.randf_range(0.0, 5.0)
				var tp := Vector3(sx * (ROAD_W + 1.4), 0.1, tz)
				var soil := Forme.mat("aiuola", "roccia", {"albedo_color": Color(0.35, 0.27, 0.2), "uv1_triplanar": true})
				Forme.mi(m, Forme.rbox(1.1, 0.1, 1.1, 0.03), soil, tp + Vector3(0, 0.02, 0))
				Arredo.tree(m, tp, r.randf_range(4.5, 6.0), r)
		# auto parcheggiata (mezza sul marciapiede, come da tradizione)
		if r.randf() < 0.5:
			var cols := [Color(0.85, 0.85, 0.86), Color(0.08, 0.08, 0.09), Color(0.2, 0.25, 0.45), Color(0.55, 0.56, 0.58), Color(0.6, 0.1, 0.1), Color(0.95, 0.85, 0.3)]
			var pc := Auto3D.build_vera(m, cols[r.randi() % cols.size()], {"targa": "AB %03d CD" % (r.randi() % 999)})
			pc.position = Vector3(sx * (ROAD_W + 0.95), 0.1, -r.randf_range(13.0, 15.5))
			pc.rotation_degrees = Vector3(0, 180.0 if sx < 0.0 else 0.0, sx * 2.0)
	return m


func _build_car() -> void:
	car = Node3D.new()
	add_child(car)
	# carrozzeria vera (la stessa delle auto in strada): da dentro si vedono cofano, montanti e specchietti
	var shell := Auto3D.build(car, Color(0.75, 0.08, 0.07), {"interno": false, "scuola": true, "targa": "SG 001 AA", "taglio": Auto3D.WS0 + 0.2, "vetri": false, "montanti": Color(0.3, 0.3, 0.32)})
	_no_shadow_tree(shell)
	var dash_m := Forme.mat("plastica_cruscotto", "plastica_auto", {"albedo_color": Color(0.17, 0.17, 0.18), "uv1_triplanar": true, "uv1_scale": Vector3(4, 4, 4)})
	var dash_m2 := Forme.mat("plastica_cruscotto2", "plastica_auto", {"albedo_color": Color(0.32, 0.32, 0.34), "uv1_triplanar": true, "uv1_scale": Vector3(4, 4, 4)})
	var piano := Forme.mat("nero_pianoforte", "", {"albedo_color": Color(0.02, 0.02, 0.025), "roughness": 0.08, "metallic": 0.3, "clearcoat_enabled": true})
	var chrome := Forme.mat("cromo", "", {"albedo_color": Color(0.85, 0.85, 0.87), "metallic": 1.0, "roughness": 0.18})
	var fabric := Forme.mat("sedile_auto", "tessuto_sedile", {"albedo_color": Color(0.35, 0.36, 0.4), "uv1_triplanar": true, "uv1_scale": Vector3(3, 3, 3)})
	var roof_m := Forme.mat("cielo_auto", "tessuto_sedile", {"albedo_color": Color(0.75, 0.74, 0.7), "uv1_triplanar": true, "uv1_scale": Vector3(5, 5, 5)})
	var glass_m := Forme.mat("parabrezza", "", {"albedo_color": Color(0.8, 0.9, 1.0, 0.05), "transparency": BaseMaterial3D.TRANSPARENCY_ALPHA, "roughness": 0.02, "metallic": 0.5, "metallic_specular": 1.0})
	dash_root = Node3D.new()
	car.add_child(dash_root)
	var W := Auto3D.W
	# plancia: corpo arrotondato, cappello degli strumenti, consolle centrale, bocchette
	Forme.mi(dash_root, Forme.rbox(1.58, 0.34, 0.5, 0.11, 6), dash_m, Vector3(0, 0.86, -0.62))
	Forme.mi(dash_root, Forme.rbox(1.56, 0.12, 0.34, 0.06, 5), dash_m, Vector3(0, 1.0, -0.66), Vector3(-6, 0, 0))
	Forme.mi(dash_root, Forme.rbox(1.5, 0.05, 0.06, 0.02), dash_m2, Vector3(0, 0.93, -0.37))
	var hood := Forme.mi(dash_root, Forme.rbox(0.46, 0.09, 0.2, 0.045, 5), dash_m, Vector3(-0.36, 1.06, -0.46), Vector3(8, 0, 0))
	hood.name = "CappelloStrumenti"
	# strumenti: tachimetro e contagiri retroilluminati, con le lancette che si muovono
	var gauges := Forme.mat("strumenti", "strumenti", {"emission_enabled": true, "emission": Color(1, 1, 1), "emission_energy_multiplier": 0.55, "roughness": 0.25})
	gauges.emission_texture = Forme.tex("strumenti_a.jpg")
	var panel := Node3D.new()
	panel.position = Vector3(-0.36, 1.0, -0.4)
	panel.rotation_degrees = Vector3(72, 0, 0)
	dash_root.add_child(panel)
	var face := Forme.mi(panel, Forme.plane(0.36, 0.18), gauges, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, false)
	face.name = "Quadro"
	var needle_m := Forme.mat("lancetta", "", {"albedo_color": Color(1, 0.3, 0.15), "emission_enabled": true, "emission": Color(1, 0.35, 0.1), "emission_energy_multiplier": 1.5})
	needles = []
	for k in 2:
		var piv := Node3D.new()
		piv.position = Vector3(-0.09 + float(k) * 0.18, 0.004, 0.0)
		panel.add_child(piv)
		Forme.mi(piv, Forme.box(0.004, 0.002, 0.07), needle_m, Vector3(0, 0, -0.03), Vector3.ZERO, Vector3.ONE, false)
		Forme.mi(piv, Forme.cyl(0.008, 0.008, 0.004, 12), piano, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, false)
		needles.append(piv)
	var glass_g := Forme.mi(panel, Forme.plane(0.37, 0.19), glass_m, Vector3(0, 0.012, 0), Vector3.ZERO, Vector3.ONE, false)
	glass_g.name = "VetroQuadro"
	# consolle centrale con la radio (Radio Maria, ovviamente) e le bocchette
	var radio_m := Forme.mat("radio", "radio", {"emission_enabled": true, "emission": Color(1, 1, 1), "emission_energy_multiplier": 0.5, "roughness": 0.1})
	radio_m.emission_texture = Forme.tex("radio_a.jpg")
	Forme.mi(dash_root, Forme.rbox(0.34, 0.4, 0.14, 0.05, 5), dash_m, Vector3(0.02, 0.8, -0.42), Vector3(-14, 0, 0))
	Forme.mi(dash_root, Forme.rbox(0.25, 0.14, 0.02, 0.012), piano, Vector3(0.02, 0.88, -0.345), Vector3(-14, 0, 0))
	Forme.mi(dash_root, Forme.plane(0.22, 0.11), radio_m, Vector3(0.02, 0.88, -0.333), Vector3(76, 0, 0), Vector3.ONE, false)
	for k in 3:
		Forme.mi(dash_root, Forme.cyl(0.018, 0.018, 0.02, 16), chrome, Vector3(-0.06 + float(k) * 0.08, 0.76, -0.36), Vector3(76, 0, 0), Vector3.ONE, false)
	for vx in [-0.68, -0.05, 0.1, 0.62]:
		var vent := Node3D.new()
		vent.position = Vector3(vx, 0.98, -0.385)
		vent.rotation_degrees = Vector3(-8, 0, 0)
		dash_root.add_child(vent)
		Forme.mi(vent, Forme.rbox(0.13, 0.07, 0.03, 0.012), piano)
		for k in 4:
			Forme.mi(vent, Forme.box(0.11, 0.004, 0.025), dash_m2, Vector3(0, -0.024 + float(k) * 0.016, 0.006), Vector3(-15, 0, 0), Vector3.ONE, false)
	# leva del cambio con la cuffia
	Forme.mi(dash_root, Forme.rbox(0.22, 0.12, 0.5, 0.05), dash_m, Vector3(0, 0.62, 0.0))
	Forme.mi(dash_root, Forme.lathe("cuffia_cambio", Forme.pts([[0.06, 0.0], [0.055, 0.03], [0.03, 0.08], [0.013, 0.12], [0.0, 0.12]]), 16), Forme.mat("pelle_volante", "pelle_volante", {}), Vector3(0, 0.68, -0.1))
	Forme.mi(dash_root, Forme.cyl(0.008, 0.008, 0.12, 8), chrome, Vector3(0, 0.82, -0.1))
	Forme.mi(dash_root, Forme.sphere(0.028, 16), piano, Vector3(0, 0.89, -0.1))
	# pannelli delle porte, cielo, sedili, montanti rivestiti
	for sx in [-1.0, 1.0]:
		Forme.mi(dash_root, Forme.rbox(0.06, 0.6, 2.1, 0.03), dash_m2, Vector3(sx * (W - 0.07), 0.68, 0.35))
		Forme.mi(dash_root, Forme.rbox(0.1, 0.05, 0.9, 0.025), dash_m, Vector3(sx * (W - 0.12), 0.92, 0.0))
		Forme.mi(dash_root, Forme.rbox(0.05, 0.25, 0.7, 0.02), fabric, Vector3(sx * (W - 0.1), 0.72, 0.05))
		Forme.mi(dash_root, Forme.rbox(0.48, 0.14, 0.52, 0.06), fabric, Vector3(sx * 0.38, 0.6, 0.35))
		Forme.mi(dash_root, Forme.rbox(0.48, 0.62, 0.13, 0.06), fabric, Vector3(sx * 0.38, 0.98, 0.66), Vector3(-14, 0, 0))
	Forme.mi(dash_root, Forme.rbox(1.42, 0.03, 1.55, 0.015), roof_m, Vector3(0, Auto3D.ROOF - 0.04, 0.7))
	Forme.mi(dash_root, Forme.rbox(1.2, 0.025, 0.12, 0.012), roof_m, Vector3(0, Auto3D.ROOF - 0.06, -0.05))
	Forme.mi(dash_root, Forme.plane(1.4, 0.95), glass_m, Vector3(0, 1.23, -0.43), Vector3(60, 0, 0), Vector3.ONE, false)
	# specchietto retrovisore con i dadi di peluche
	Forme.mi(dash_root, Forme.rbox(0.26, 0.075, 0.035, 0.025), dash_m, Vector3(0, 1.4, -0.12), Vector3(-8, 0, 0))
	Forme.mi(dash_root, Forme.box(0.235, 0.058, 0.004), chrome, Vector3(0, 1.4, -0.1), Vector3(-8, 0, 0), Vector3.ONE, false)
	Forme.mi(dash_root, Forme.cyl(0.008, 0.008, 0.08, 8), dash_m, Vector3(0, 1.46, -0.12))
	dice = Node3D.new()
	dice.position = Vector3(0, 1.36, -0.12)
	dash_root.add_child(dice)
	var fuzz := Forme.mat("dadi_peluche", "pile", {"albedo_color": Color(0.95, 0.2, 0.55)})
	var dot := Forme.mat("puntini_dadi", "", {"albedo_color": Color(0.05, 0.05, 0.05)})
	for k in 2:
		Forme.mi(dice, Forme.cyl(0.0015, 0.0015, 0.12, 4), dot, Vector3(-0.02 + k * 0.04, -0.06, 0))
		Forme.mi(dice, Forme.rbox(0.045, 0.045, 0.045, 0.012), fuzz, Vector3(-0.02 + k * 0.045, -0.14 - k * 0.02, 0), Vector3(20 * k, 30, 10))
	# volante: il perno e' inclinato come il piantone, la corona gira attorno al suo asse
	var col_m := Forme.mat("piantone", "plastica_auto", {"albedo_color": Color(0.12, 0.12, 0.13), "uv1_triplanar": true, "uv1_scale": Vector3(6, 6, 6)})
	wheel_pivot = Node3D.new()
	wheel_pivot.position = Vector3(-0.36, 0.95, -0.1)
	wheel_pivot.rotation_degrees = Vector3(62, 0, 0)
	dash_root.add_child(wheel_pivot)
	Forme.mi(wheel_pivot, Forme.cyl(0.04, 0.055, 0.26, 16), col_m, Vector3(0, -0.15, 0))
	wheel = Node3D.new()
	wheel_pivot.add_child(wheel)
	var leather := Forme.mat("pelle_volante", "pelle_volante", {"uv1_scale": Vector3(3, 1, 1)})
	var rim_prof := PackedVector2Array()
	for k in 17:
		var a := -PI * 0.5 + TAU * float(k) / 16.0
		rim_prof.append(Vector2(0.18 + cos(a) * 0.017, sin(a) * 0.02))
	Forme.mi(wheel, Forme.lathe("corona_volante", rim_prof, 64, 0.05), leather)
	Forme.mi(wheel, Forme.rbox(0.15, 0.05, 0.12, 0.03, 5), col_m, Vector3(0, 0.02, 0.0))
	Forme.mi(wheel, Forme.cyl(0.012, 0.012, 0.004, 20), Forme.mat("stemma_volante", "", {"albedo_color": Color(0.45, 0.06, 0.05), "roughness": 0.35, "metallic": 0.2}), Vector3(0, 0.046, 0.0), Vector3.ZERO, Vector3.ONE, false)
	for a in [90.0, 270.0, 0.0]:            # razze a destra, sinistra e in basso (la terza verso le gambe)
		var ar := deg_to_rad(a)
		Forme.mi(wheel, Forme.rbox(0.035, 0.016, 0.12, 0.007), col_m, Vector3(sin(ar) * 0.11, 0.008, cos(ar) * 0.11), Vector3(0, a, 0))
	# mani vere (le stesse dei personaggi) chiuse a pugno sulla corona, alle dieci e dieci
	var skin := Forme.mat("pelle_io", "pelle_umana", {"subsurf_scatter_enabled": true, "subsurf_scatter_strength": 0.35, "subsurf_scatter_skin_mode": true, "normal_scale": 0.5})
	var sleeve := Forme.mat("felpa_patente", "velluto", {"albedo_color": Color(0.22, 0.3, 0.5), "uv1_triplanar": true, "uv1_scale": Vector3(9, 9, 9), "normal_scale": 0.5})
	var rib := Forme.mat("felpa_polsino_patente", "velluto", {"albedo_color": Color(0.3, 0.4, 0.62), "uv1_triplanar": true, "uv1_scale": Vector3(20, 20, 20)})
	hands = []
	arms = []
	for side in [-1.0, 1.0]:
		var ang: float = deg_to_rad(60.0) * side           # dalle "dieci" alle "due"
		var gp := Vector3(sin(ang) * 0.18, 0.0, -cos(ang) * 0.18)
		var rr := Vector3(gp.x, 0, gp.z).normalized()
		var nn := Vector3.UP
		var yy := (rr * 0.55 - nn * 0.3).normalized()
		var zz := -nn
		zz = (zz - yy * zz.dot(yy)).normalized()
		var xx := yy.cross(zz)
		var hb := Basis(xx, yy, zz)
		var hand := Node3D.new()
		var mi := MeshInstance3D.new()
		mi.mesh = Ragazza._mesh(GD.MANO_PRESA, side < 0.0)
		mi.material_override = skin
		hand.add_child(mi)
		hand.transform = Transform3D(hb.scaled(Vector3.ONE * 1.12), gp - hb * (Ragazza.GRIP * 1.12))
		hand.set_meta("gp", gp)
		wheel.add_child(hand)
		hands.append(hand)
		var fa := Forme.mi(dash_root, A.avambraccio(0.36, 0.04, 0.033, 0.88, 0.6), sleeve)     # manica della felpa con le grinze
		var cf := Forme.mi(dash_root, Forme.cyl(0.031, 0.033, 0.04, 20), rib)
		arms.append([fa, cf, Vector3(float(side) * 0.3 - 0.36, 0.72, 0.3)])
	for n in [wheel, dash_root]:
		_no_shadow_tree(n)
	# l'esaminatore, sul sedile del passeggero: un personaggio vero (calvo, baffi, occhiali, giacca di velluto)
	examiner = Ragazza.new()
	examiner.variant = "figlio"
	examiner.look = {"capelli": Color(0.42, 0.42, 0.44), "maglia": Color(0.36, 0.28, 0.2), "pelle": Color(0.84, 0.68, 0.6),
		"calvo": true, "baffi": true, "occhiali": Color(0.08, 0.07, 0.06), "cravatta": Color(0.45, 0.08, 0.1), "sudore": false}
	examiner.position = Vector3(0.38, 0.06, 0.36)
	examiner.rotation_degrees = Vector3(0, 180, 0)
	examiner.scale = Vector3.ONE * 0.97
	car.add_child(examiner)
	examiner_head = Node3D.new()
	examiner_arm = Node3D.new()
	car.add_child(examiner_head)
	car.add_child(examiner_arm)
	var clip := Forme.mat("cartellina_esame", "cartellina", {})
	clipboard = Forme.mi(car, Forme.rbox(0.24, 0.012, 0.32, 0.006), clip, Vector3(0.36, 0.78, -0.02), Vector3(-35, 10, 0))
	# camera del guidatore
	cam = make_camera(70.0, 160.0)
	cam.position = DRIVER
	cam.rotation_degrees = Vector3(-4, 0, 0)
	car.add_child(cam)
	var inside := OmniLight3D.new()
	inside.position = Vector3(0, 1.35, 0.1)
	Forme.put(inside, {"light_color": Color(1, 0.95, 0.9), "light_energy": 0.9, "omni_range": 2.6, "shadow_enabled": false})
	car.add_child(inside)


func _no_shadow_tree(n: Node) -> void:
	if n is GeometryInstance3D:
		(n as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for ch in n.get_children():
		_no_shadow_tree(ch)


func _between(n: Node3D, a: Vector3, b: Vector3) -> void:
	var yv := b - a
	var ln := yv.length()
	yv = yv.normalized()
	var ref := Vector3.BACK if absf(yv.dot(Vector3.BACK)) < 0.95 else Vector3.RIGHT
	var xv := yv.cross(ref).normalized()
	var zv := xv.cross(yv)
	n.transform = Transform3D(Basis(xv, yv, zv), (a + b) * 0.5)
	if n.has_meta("len"):
		pass


func _update_arms() -> void:
	# mani: il pugno resta sulla corona (stessa presa) ma il polso e' DRITTO, in linea con
	# l'avambraccio che arriva dal gomito; si riorienta a ogni fotogramma mentre il volante gira.
	var inv := dash_root.global_transform.affine_inverse()
	for k in hands.size():
		var hand: Node3D = hands[k]
		var gp: Vector3 = hand.get_meta("gp")
		var wt := inv * wheel.global_transform              # dallo spazio del volante a quello del cruscotto
		var g := wt * gp
		var tan := (wt.basis * Vector3(cos(atan2(gp.x, -gp.z)), 0.0, sin(atan2(gp.x, -gp.z)))).normalized()
		var ax := (wt.basis * Vector3.UP).normalized()      # asse del piantone, verso il guidatore
		var el: Vector3 = arms[k][2]
		var f := (g - el).normalized()
		var yv := (f - tan * f.dot(tan)).normalized()
		var xv := tan
		var zv := xv.cross(yv)
		if zv.dot(-ax) < 0.0:                               # palmo verso il volante, dorso verso il guidatore
			xv = -xv
			zv = -zv
		var hb := Basis(xv, yv, zv).scaled(Vector3.ONE * 1.12)
		var local := Transform3D(hb, g - hb * Ragazza.GRIP)
		hand.global_transform = dash_root.global_transform * local
	for k in hands.size():
		var hand: Node3D = hands[k]
		var wr := dash_root.to_local(hand.global_transform * Vector3(0, -0.01, -0.005))
		var fdir := dash_root.global_transform.basis.inverse() * (hand.global_transform.basis * Vector3.UP).normalized()
		var arm: Array = arms[k]
		var el: Vector3 = arm[2]
		var fa: MeshInstance3D = arm[0]
		var cf: MeshInstance3D = arm[1]
		_between(fa, el, wr - fdir * 0.04)
		fa.scale = Vector3(1, (el.distance_to(wr) - 0.02) / 0.36, 1)
		_between(cf, wr - fdir * 0.06, wr - fdir * 0.02)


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
			var pole := Forme.mat("palo_semaforo", "", {"albedo_color": Color(0.15, 0.17, 0.15), "metallic": 1.0, "roughness": 0.5})
			var paint := Forme.mat("vernice_strada", "", {})
			Forme.mi(n, Forme.cyl(0.08, 0.09, 5.6, 10), pole, Vector3(ROAD_W + 0.4, 2.8, 0))
			# braccio sopra la corsia: il secondo semaforo e' proprio davanti al guidatore
			Forme.mi(n, Forme.box(ROAD_W + 0.4 - 1.5, 0.1, 0.1), pole, Vector3((ROAD_W + 0.4 + 1.5) * 0.5, 5.45, 0))
			var lights: Array = []
			var halos: Array = []
			# SEMAFORO VERO: cassetta rettangolare scura con pannello nero bordato di bianco dietro, tre lenti a cupola
			# incassate in un anello nero, ognuna con la sua visiera a mezzo tubo. Quando cambia colore si accende
			# SOLO la cupola di quella luce: la cassetta resta scura, le altre due lenti restano vetro spento.
			var cassa := Forme.mat("cassa_semaforo", "", {"albedo_color": Color(0.06, 0.07, 0.06), "roughness": 0.55, "metallic": 0.15})
			var nero := Forme.mat("lanterna_semaforo", "", {"albedo_color": Color(0.02, 0.02, 0.022), "roughness": 0.85, "disable_fog": true, "liscio": true})
			var bianco := Forme.mat("bordo_pannello_semaforo", "", {"albedo_color": Color(0.85, 0.85, 0.82), "roughness": 0.7})
			var visiera := Forme.mat("visiera_semaforo", "", {"albedo_color": Color(0.03, 0.035, 0.03), "roughness": 0.6, "cull_mode": BaseMaterial3D.CULL_DISABLED})
			var cupola := SphereMesh.new()
			cupola.radius = 0.2
			cupola.height = 0.2
			cupola.is_hemisphere = true
			cupola.radial_segments = 24
			cupola.rings = 8
			for head in [Vector3(ROAD_W + 0.4, 3.75, 0), Vector3(1.75, 4.75, 0)]:
				var hc: Vector3 = head
				Forme.mi(n, Forme.box(1.12, 2.16, 0.02), bianco, hc + Vector3(0, 0, -0.2))
				Forme.mi(n, Forme.box(1.0, 2.04, 0.025), nero, hc + Vector3(0, 0, -0.19), Vector3.ZERO, Vector3.ONE, false)
				Forme.mi(n, Forme.rbox(0.62, 1.86, 0.34, 0.05), cassa, hc)
				for k in 3:
					var col: Color = [Color(1, 0.12, 0.05), Color(1, 0.62, 0.05), Color(0.1, 1.0, 0.45)][k]
					var lm: StandardMaterial3D = o.get("mat_%d" % k, null)
					var hm: ShaderMaterial = o.get("alone_%d" % k, null)
					if lm == null:
						# vetro colorato: spento e' scuro e lucido (riflette il cielo), acceso e' pieno di luce
						lm = StandardMaterial3D.new()
						lm.albedo_color = col * 0.1
						lm.roughness = 0.12
						lm.emission_enabled = true
						lm.emission = col
						lm.emission_energy_multiplier = 0.0
						lm.disable_fog = true
						o["mat_%d" % k] = lm
						lights.append(lm)
						hm = ShaderMaterial.new()
						hm.shader = _alone_shader()
						hm.set_shader_parameter("col", col)
						o["alone_%d" % k] = hm
						halos.append(hm)
					var lp := hc + Vector3(0, 0.58 - k * 0.58, 0.17)
					# anello nero in cui e' incassata la lente
					Forme.mi(n, Forme.cyl(0.25, 0.25, 0.03, 24), nero, lp + Vector3(0, 0, 0.005), Vector3(90, 0, 0), Vector3.ONE, false)
					# lente a cupola (mezza sfera schiacciata) rivolta verso chi guida
					Forme.mi(n, cupola, lm, lp + Vector3(0, 0, 0.015), Vector3(90, 0, 0), Vector3(1, 0.55, 1), false)
					# visiera a mezzo tubo sopra la lente
					Forme.mi(n, _visiera_mesh(), visiera, lp + Vector3(0, 0, 0.02), Vector3.ZERO, Vector3.ONE, false)
					# bagliore piccolo, solo attorno alla lente accesa (si vede anche da lontano, non copre la cassetta)
					var q := QuadMesh.new()
					q.size = Vector2(0.95, 0.95)
					Forme.mi(n, q, hm, lp + Vector3(0, 0, 0.16), Vector3.ZERO, Vector3.ONE, false)
			o["lights"] = lights
			o["halos"] = halos
			Forme.mi(n, Forme.box(ROAD_W, 0.004, 0.4), paint, Vector3(ROAD_W / 2.0, 0.003, 0.3), Vector3.ZERO, Vector3.ONE, false)
			_set_light(o, 0)
		"buca":
			o["x"] = [1.75, 1.75, 0.6, 2.6][rng.randi() % 4]
			var hole := Forme.mat("buca", "asfalto", {"albedo_color": Color(0.25, 0.24, 0.24), "uv1_scale": Vector3(0.5, 0.5, 0.5)})
			var water := Forme.mat("acqua_buca", "", {"albedo_color": Color(0.3, 0.32, 0.3), "roughness": 0.02, "metallic": 0.3})
			# BUCA PROFONDA: il disco sulla strada disegna dentro di se' un buco vero (pareti che scendono per
			# 45 cm e fondo nero con l'acqua), calcolato dal punto di vista della camera: da qualunque angolo
			# sembra scavato nell'asfalto. Bordo d'asfalto rotto chiaro tutto intorno per farla notare da lontano.
			var lip := Forme.mat("bordo_buca_chiaro", "", {"albedo_color": Color(0.78, 0.76, 0.72), "roughness": 0.95})
			var bx := Vector3(o["x"], 0.0, 0)
			Forme.mi(n, Forme.lathe("bordo_buca3", Forme.pts([[0.86, 0.0], [1.24, 0.0], [1.17, 0.06], [1.04, 0.1], [0.93, 0.075], [0.86, 0.05]]), 28), lip, bx, Vector3.ZERO, Vector3(1, 1, 1.45))
			for k in 9:
				var ca := TAU * float(k) / 9.0 + rng.randf() * 0.4
				Forme.mi(n, Forme.box(rng.randf_range(0.13, 0.24), rng.randf_range(0.04, 0.09), rng.randf_range(0.08, 0.18)), lip, bx + Vector3(cos(ca) * 1.24, 0.04, sin(ca) * 1.76), Vector3(rng.randf_range(-15, 15), rad_to_deg(ca), rng.randf_range(-15, 15)))
			var pm := PlaneMesh.new()
			pm.size = Vector2(2.3 * 1.1 * 0.8, 2.3 * 1.45 * 1.1 * 0.8)
			var pit := Forme.mi(n, pm, _buca_mat(), bx + Vector3(0, 0.012, 0), Vector3.ZERO, Vector3.ONE, false)
			pit.extra_cull_margin = 1.0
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
			var skin := Forme.mat("pelle_persona", "pelle_umana", {"subsurf_scatter_enabled": true, "subsurf_scatter_strength": 0.4, "rim_enabled": true, "rim": 0.5, "rim_tint": 0.4})
			Forme.mi(guy, Forme.box(0.15, 0.05, 0.9), Forme.mat("nero_lucido", "", {}), Vector3(0, 0.1, 0))
			Forme.mi(guy, Forme.cyl(0.02, 0.02, 1.0, 8), Forme.mat("cromo", "", {}), Vector3(0, 0.6, -0.4))
			# il ragazzo in piedi sulla pedana, mani sul manubrio (guarda verso -Z, dove va il monopattino)
			var rider := A.passante(guy, {"felpa": hood, "pelle": skin, "pantaloni": Forme.mat("jeans_monopattino", "jeans", {"uv1_triplanar": true, "uv1_scale": Vector3(5, 5, 5)}),
				"capelli": Forme.mat("capelli_monopattino", "", {"albedo_color": Color(0.08, 0.05, 0.03), "roughness": 0.8}), "scarpe": Forme.mat("scarpe_monopattino", "", {"albedo_color": Color(0.95, 0.95, 0.95)})},
				0.125, [Vector3(0.2, 1.08, 0.4), Vector3(-0.2, 1.08, 0.4)])
			rider.rotation.y = PI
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
	var plates := ["AB 123 CD", "FG 404 ZZ", "MA 333 MA", "EH 000 BO", "NA 777 GG"]
	var c := Auto3D.build_vera(n, col, {"targa": plates[rng.randi() % plates.size()], "frecce": hazard})
	c.position = p
	if hazard:
		c.set_meta("hazard", c.get_meta("blinkers"))
		var l := Label3D.new()
		Forme.put(l, {"text": "TORNO SUBITO\n(UN CAFFE')", "font_size": 30, "pixel_size": 0.004, "modulate": Color(1, 1, 1), "outline_size": 10, "billboard": BaseMaterial3D.BILLBOARD_ENABLED})
		l.position = Vector3(0, 2.3, 0)
		c.add_child(l)


static var _alone: Shader = null
static var _visiera: ArrayMesh = null

# visiera del semaforo: mezzo tubo (meta' di sopra) lungo 30 cm che sporge davanti alla lente
static func _visiera_mesh() -> ArrayMesh:
	if _visiera == null:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var r := 0.245
		var L := 0.3
		var seg := 14
		for i in seg:
			var a0 := PI * (1.16 * float(i) / seg - 0.08)
			var a1 := PI * (1.16 * float(i + 1) / seg - 0.08)
			var p0 := Vector3(cos(a0) * r, sin(a0) * r, 0)
			var p1 := Vector3(cos(a1) * r, sin(a1) * r, 0)
			var n0 := Vector3(cos(a0), sin(a0), 0)
			var n1 := Vector3(cos(a1), sin(a1), 0)
			# leggermente svasata verso la punta
			var q0 := p0 * 1.08 + Vector3(0, 0, L)
			var q1 := p1 * 1.08 + Vector3(0, 0, L)
			for v in [[p0, n0], [q0, n0], [p1, n1], [p1, n1], [q0, n0], [q1, n1]]:
				st.set_normal(v[1])
				st.add_vertex(v[0])
		_visiera = st.commit()
	return _visiera
static var _buca: ShaderMaterial = null

# interno della buca: per ogni pixel del disco segue il raggio della camera dentro un cilindro ellittico
# profondo PROF e colora la parete o il fondo che incontra (piu' scuro in basso, acqua sul fondo)
static func _buca_mat() -> ShaderMaterial:
	if _buca == null:
		var sh := Shader.new()
		sh.code = """
shader_type spatial;
render_mode unshaded, cull_back, shadows_disabled, fog_disabled;
uniform float prof = 0.5;
uniform vec2 raggio = vec2(0.91, 1.32);
varying vec3 lp;
float h(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
void vertex() { lp = VERTEX; }
void fragment() {
	vec3 cam = (inverse(MODEL_MATRIX) * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz;
	vec2 q = lp.xz / raggio;
	float ang = atan(q.y, q.x);
	float bordo = 1.0 + 0.07 * sin(ang * 5.0) + 0.04 * sin(ang * 11.0 + 1.3);
	if (length(q) > bordo) discard;
	q /= bordo;
	vec3 d = normalize(lp - cam);
	vec2 v = d.xz / (raggio * bordo);
	float a = dot(v, v);
	float b = 2.0 * dot(q, v);
	float c = dot(q, q) - 1.0;
	float t = (-b + sqrt(max(b * b - 4.0 * a * c, 0.0))) / (2.0 * max(a, 1e-5));
	float y = d.y * t;
	vec3 col;
	if (-y < prof) {
		// parete: asfalto spaccato, sempre piu' buio scendendo
		vec2 w = q + v * t;
		float k = -y / prof;
		float strie = 0.75 + 0.25 * h(floor(vec2(atan(w.y, w.x) * 14.0, -y * 30.0)));
		col = mix(vec3(0.035, 0.032, 0.03), vec3(0.0), pow(k, 0.5)) * strie;
	} else {
		// fondo: quasi nero, con una pozza d'acqua sporca che riflette un po' di cielo
		float tf = -prof / d.y;
		vec2 f = q + v * tf;
		float pozza = smoothstep(0.62, 0.5, length(f - vec2(0.1, 0.05)));
		col = mix(vec3(0.0), vec3(0.012, 0.014, 0.018), pozza);
	}
	ALBEDO = col;
}
"""
		_buca = ShaderMaterial.new()
		_buca.shader = sh
	return _buca

# alone del semaforo: disco luminoso sempre rivolto alla camera, additivo, la nebbia non lo spegne
static func _alone_shader() -> Shader:
	if _alone == null:
		_alone = Shader.new()
		_alone.code = """
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
uniform vec4 col : source_color = vec4(1.0);
uniform float forza = 0.0;
void vertex() {
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
}
void fragment() {
	float d = length(UV - 0.5) * 2.0;
	float a = pow(clamp(1.0 - d, 0.0, 1.0), 2.2) * forza;
	ALBEDO = col.rgb * a * 3.0;
}
"""
	return _alone


func _set_light(o: Dictionary, phase: int) -> void:
	o["phase"] = phase
	var lights: Array = o["lights"]
	var on := 2 if phase == 0 or phase == 3 else (1 if phase == 1 else 0)
	for k in 3:
		var lm: StandardMaterial3D = lights[k]
		lm.emission_energy_multiplier = 7.0 if k == on else 0.0
		lm.albedo_color = lm.emission * (0.9 if k == on else 0.1)
	var halos: Array = o.get("halos", [])
	for k in halos.size():
		(halos[k] as ShaderMaterial).set_shader_parameter("forza", 0.55 if k == on else 0.0)
	var col: Color = [Color(1, 0.15, 0.08), Color(1, 0.7, 0.1), Color(0.2, 1.0, 0.35)][on]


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
	look_ex = 1.8
	Forme.sfx(self, "errore_esame.wav", -2.0)
	hud.notice(tr("ERRORE: ") + tr(txt))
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
					if absf(cx - float(o["x"])) < 0.92:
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
	look_ex = 1.8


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
	if Pad.asse_x() != 0.0:
		dir = Pad.asse_x()      # stick del controller: inclinazione analogica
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
		next_spawn = dist + rng.randf_range(16.0, 25.0) - diff * 6.0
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
	_update_arms()
	if needles.size() == 2:
		# tachimetro: 0-180 km/h su 270 gradi; contagiri che sale con la marcia
		var kmh := speed * 3.6
		(needles[0] as Node3D).rotation.y = deg_to_rad(135.0 - kmh / 180.0 * 270.0)
		var rpm := 0.9 + fmod(kmh, 30.0) / 30.0 * 3.0 + (0.4 if speed > 0.5 else 0.0)
		(needles[1] as Node3D).rotation.y = deg_to_rad(135.0 - rpm / 8.0 * 270.0)
	dice.rotation.z = sin(t * 2.0) * 0.1 - steer * 0.3
	dice.rotation.x = clampf(-speed * 0.01, -0.3, 0.3)
	examiner_arm.rotation.x = lerpf(examiner_arm.rotation.x, 0.0, minf(1.0, delta * 2.0))
	if examiner != null and cam != null:
		# guarda la strada, ma quando sbagli si gira verso di te
		var at_me := errors > 0 and err_cool > 0.3 or fmod(t, 9.0) < 1.6
		examiner.look_target = cam.global_position if at_me else car.to_global(Vector3(0.38 + sin(t * 0.4) * 0.6, 1.1, -8.0))
		examiner.set_mode("offesa" if err_cool > 0.4 else "ascolta")
		examiner.talking = hud != null and hud.has_method("is_saying") and hud.is_saying()
	look_ex = maxf(0.0, look_ex - delta)
	var yaw := lerpf(0.0, -0.75, smoothstep(0.0, 0.5, minf(look_ex, 1.8 - look_ex + 0.5)) if look_ex > 0.0 else 0.0)
	cam_yaw = lerpf(cam_yaw, yaw, minf(1.0, delta * 5.0))
	cam.rotation = Vector3(deg_to_rad(-5.0) + sin(t * 30.0) * bump * 0.01, -steer * 0.06 + cam_yaw, -steer * 0.015)
	if state == S.INTRO:
		car.position = Vector3(cx, 0, -dist)
