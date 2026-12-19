extends "res://livello_base.gd"
# LIVELLO 10 - L'EREDITA' (boss). Lo zio Gino ha lasciato tutto "a chi arriva prima".
# Giardino della villa, vista dall'alto che segue il figlio, movimento libero.
# Dalle finestre il cugino butta fuori l'eredita' (dentiera d'oro, TV a tubo, il gatto...): prendila
# e portala nel TUO baule prima che lo faccia la zia Carmela, che la porta nel suo e ti prende a borsettate.
# SHIFT = spintone: se la colpisci mentre porta qualcosa, lo molla. Dalla fase 2 tira le bomboniere.
# Vinci a 150.000 euro o se allo scadere (arriva il notaio) ne hai piu' di lei.
#   WASD / frecce  corri      SHIFT / SPAZIO  spintone      E  molla l'oggetto      I / O / P  la mamma

const BossCutscene := preload("res://boss_cutscene.gd")
const Corpo := preload("res://corpo.gd")
const Auto3D := preload("res://auto3d.gd")
const Arredo := preload("res://arredo3d.gd")
const Pub := preload("res://pub_asset.gd")

const AREA := Rect2(-11.4, -7.7, 22.8, 15.0)     # x, z del prato calpestabile
const ME_R := 0.32
const ZIA_R := 0.36
const ME_SPEED := 5.0
const DASH_V := 11.5
const DASH_T := 0.24
const DASH_CD := 1.7
const GOAL := 150
const MY_TRUNK := Vector2(-7.4, 5.0)
const ZIA_TRUNK := Vector2(7.4, 5.0)
const DROP_R := 1.3
const PICK_R := 0.9
const CAM_OFF := Vector3(0.0, 8.6, 7.0)
const BOMB_V := 10.0
const WINDOWS := [-8.0, -4.0, 4.0, 8.0]

# nome, valore (migliaia di euro), peso (moltiplica la velocita'), tipo
const ITEMS := [
	["DENTIERA D'ORO", 18, 1.0, "dentiera"],
	["ROLEX (FORSE FALSO)", 14, 1.0, "rolex"],
	["SERVIZIO BUONO", 14, 0.8, "piatti"],
	["TV A TUBO", 10, 0.62, "tv"],
	["QUADRO DELLO ZIO", 8, 0.85, "quadro"],
	["GRAPPA DEL '74", 7, 1.0, "grappa"],
	["IL GATTO", 12, 0.9, "gatto"],
	["LAMPADARIO DI MURANO", 12, 0.7, "lampadario"],
	["SCHEDINA (VINCENTE?)", 6, 1.0, "schedina"],
	["BUONI DEL TESORO", 16, 1.0, "btp"],
	["MOKA DA 12", 9, 0.9, "moka"],
]
# frasi della zia (fumetto sopra la testa)
const ZIA_GRAB := ["QUESTO ERA MIO!", "ME L'AVEVA PROMESSO!", "LUI VOLEVA COSI'!", "IO L'HO ASSISTITO!", "TU NON VENIVI MAI!"]
const ZIA_HIT := ["MALEDUCATO!", "A TUA ZIA?!", "LO DICO A TUA MADRE!", "IO TI HO CAMBIATO I PANNOLINI!"]
const ZIA_HURT := ["AHI LA SCIATICA!", "LA PERMANENTE!!", "CHIAMO L'AVVOCATO!", "ASSASSINO!"]

var me
var zia
var cam: Camera3D
var cam_focus := Vector3.ZERO
var shake := 0.0
var obstacles: Array = []        # [{p: Vector2, r: float}]
var items: Array = []
var bombs: Array = []
var item_deck: Array = []
var item_id := 0

var me_p := Vector2(-4.0, 3.5)
var me_v := Vector2.ZERO
var me_dir := Vector2(0, -1)
var me_item: Dictionary = {}
var me_mollato: Dictionary = {}    # oggetto appena mollato con E: non si riprende finche' non ti allontani
var me_mollato_t := 0.0
var me_stun := 0.0
var invuln := 0.0
var dash_t := 0.0
var dash_cd := 0.0
var my_score := 0

var zia_p := Vector2(4.0, 3.5)
var zia_v := Vector2.ZERO
var zia_dir := Vector2(0, -1)
var zia_item: Dictionary = {}
var zia_state := "idle"
var zia_t := 0.0
var zia_target: Dictionary = {}
var zia_think := 0.0
var zia_score := 0
var throw_cd := 4.0
var swung := false
var thrown := false
var phase := 1
var spawn_t := 1.0
var wish_t := 9.0
var wish_kind := ""
var end_t := 0.0
var end_win := false
var step_me := 0
var step_zia := 0

var bar: BossBar
var cine: Node = null              # cutscene d'ingresso della zia in corso
var cine_fatta := false
var balloon: Label3D
var balloon_t := 0.0
var my_ring: MeshInstance3D
var zia_ring: MeshInstance3D
var _shadow_m: StandardMaterial3D


func _init() -> void:
	level_num = 10
	level_name = "L'EREDITA'"
	level_time = 110.0
	next_scene = "res://aldila3d.tscn"
	music_file = "musica_eredita.ogg"
	music_db = -9.0
	q_slow = 6.5
	q_fast = 4.3
	gap_min = 2.5
	gap_max = 4.5
	intro_text = "Lo zio Gino ha lasciato tutto \"a chi arriva prima\".\nLa zia Carmela e' gia' in giardino. Con la borsetta.\n\nWASD / frecce  corri      SHIFT  spintone (le fa mollare quello che porta)\nE  molla l'oggetto      I / O / P (1 / 2 / 3)  rispondi alla mamma\n\nPorta l'eredita' nel TUO baule: arriva a 150.000 euro prima di lei.\nTra 110 secondi arriva il notaio."
	win_text = "La zia Carmela e' seduta sul prato.\n\"Era mio il servizio buono...\"\nIl notaio ha detto che il gatto ti preferisce."
	ansia_lose_text = "La mamma ha chiamato la zia Carmela\nper chiederle perche' non rispondi.\nOra sono alleate."
	mom_questions = [
		{"q": "Hai preso il servizio buono? Quello col bordo d'oro!", "a": ["Sto arrivando, mamma", "L'ha preso la zia", "Che servizio?"], "good": 0},
		{"q": "La Carmela c'e'? E' venuta col borsone, vero?", "a": ["Col borsone e il carrello", "No, e' a messa", "C'e' solo il gatto"], "good": 0},
		{"q": "La dentiera d'oro e' di famiglia. Non farla prendere a lei.", "a": ["La porto a casa, mamma", "Gliel'ho regalata", "Me la provo"], "good": 0},
		{"q": "Lo zio a me voleva bene. Scrivilo da qualche parte.", "a": ["Lo dico al notaio", "Non e' vero", "Chi era lo zio?"], "good": 0},
		{"q": "Il gatto lascialo alla zia, che a casa non c'e' posto.", "a": ["Va bene, niente gatto", "L'ho gia' in braccio", "Il gatto vale 12.000"], "good": 0},
		{"q": "Ti sei messo la giacca scura? E' pur sempre un lutto.", "a": ["Sì, nera, mamma", "Ho la felpa", "Sono in pigiama"], "good": 0},
		{"q": "Non litigare con la zia. Prendi le cose e basta.", "a": ["Certo, con educazione", "Le ho dato uno spintone", "Litigo solo un po'"], "good": 0},
		{"q": "C'e' ancora la grappa del '74? Quella e' di papa'.", "a": ["La metto in salvo", "L'ho bevuta", "L'ha bevuta la zia"], "good": 0},
		{"q": "Il notaio quando arriva? Fatti dare anche il suo numero.", "a": ["Arriva tra poco, mamma", "E' single", "Non c'e' nessun notaio"], "good": 0},
		{"q": "Hai mangiato? Lì c'era il buffet del funerale.", "a": ["Sì, i tramezzini", "Il buffet e' nel baule", "Non ancora"], "good": 0},
		{"q": "Il lampadario di Murano no, che e' brutto. Prendilo lo stesso.", "a": ["Lo prendo, mamma", "Lo lascio", "E' gia' rotto"], "good": 0},
	]


# ------------------------------------------------------------ scena

func _build_level() -> void:
	var env := make_env({"ambient_light_energy": 0.55, "tonemap_exposure": 1.0, "fog_enabled": true, "fog_light_color": Color(0.95, 0.78, 0.6),
		"fog_density": 0.006, "fog_sky_affect": 0.3}, {
		"sky_top_color": Color(0.32, 0.45, 0.72), "sky_horizon_color": Color(0.98, 0.78, 0.55),
		"ground_bottom_color": Color(0.25, 0.3, 0.2), "ground_horizon_color": Color(0.8, 0.7, 0.55), "sky_energy_multiplier": 1.0})
	if QUALITY >= 1:
		Forme.put(env, {"ssao_radius": 1.4, "ssao_intensity": 1.5})
	var sun := DirectionalLight3D.new()
	sun.transform.basis = Basis.looking_at(Vector3(0.4, -0.82, -0.3).normalized(), Vector3.UP)
	Forme.put(sun, {"light_color": Color(1.0, 0.86, 0.68), "light_energy": 1.5, "shadow_enabled": true,
		"directional_shadow_max_distance": 45.0, "shadow_blur": 1.5})
	add_child(sun)
	_build_garden()
	_build_villa()
	_build_cars()
	me = Corpo.new("figlio")
	me.modello = "figlio"
	add_child(me)
	zia = Corpo.new("zia")
	zia.modello = "zia"
	add_child(zia)
	_place(me, me_p, me_dir)
	_place(zia, zia_p, zia_dir)
	balloon = Label3D.new()
	Forme.put(balloon, {"font_size": 64, "pixel_size": 0.01, "billboard": BaseMaterial3D.BILLBOARD_ENABLED, "no_depth_test": true,
		"modulate": Color(1, 0.92, 0.95), "outline_size": 18, "outline_modulate": Color(0.3, 0.05, 0.2), "visible": false})
	add_child(balloon)
	cam = make_camera(46.0, 90.0)
	add_child(cam)
	item_deck = range(ITEMS.size())
	item_deck.shuffle()
	# l'eredita' gia' sul prato all'inizio
	for k in 4:
		var p := _free_spot()
		_spawn_item(Vector3(p.x, 0.0, p.y), p, 0.0)
	_update_camera(1.0, true)


func _before_hud(h) -> void:
	h.notice_y = 470.0


func _after_hud() -> void:
	bar = BossBar.new()
	bar.font = load("res://assets/font/Poppins-Bold.ttf")
	hud.add_child(bar)
	hud.move_child(bar, 0)


func _ground_mat() -> ShaderMaterial:
	# prato vero: texture d'erba (fili, trifoglio, zolle di terra) ripetuta ogni ~2.5 m, piu' una
	# variazione larga (zone piu' verdi, piu' secche) e le strisce del tosaerba, come nei giardini veri
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
uniform sampler2D n1 : repeat_enable, filter_linear_mipmap;
uniform sampler2D alb : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D nrm : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D orm : repeat_enable, filter_linear_mipmap_anisotropic;
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 uv = wp.xz * 0.4;
	vec2 uv2 = wp.xz * 0.13 + vec2(0.37, 0.71);
	float a = texture(n1, wp.xz * 0.04).r;
	float b = texture(n1, wp.xz * 0.21).r;
	vec3 c1 = texture(alb, uv).rgb;
	vec3 c2 = texture(alb, uv2).rgb;
	vec3 col = mix(c1, c2, 0.35);
	float stripe = step(0.5, fract(wp.x / 2.6)) * 0.08 - 0.04;
	col *= (0.82 + 0.32 * a) * (1.0 + stripe);
	col = mix(col, col * vec3(1.15, 1.05, 0.7), smoothstep(0.6, 0.85, b) * 0.45);   // erba secca qua e la'
	ALBEDO = col * 0.92;
	vec3 o = texture(orm, uv).rgb;
	AO = o.r;
	AO_LIGHT_AFFECT = 0.4;
	ROUGHNESS = 0.94;
	NORMAL_MAP = texture(nrm, uv).rgb;
	NORMAL_MAP_DEPTH = 1.2;
}
"""
	var m := ShaderMaterial.new()
	m.shader = sh
	var nt := NoiseTexture2D.new()
	var fn := FastNoiseLite.new()
	fn.seed = 77
	fn.frequency = 0.012
	nt.noise = fn
	nt.seamless = true
	nt.width = 512
	nt.height = 512
	m.set_shader_parameter("n1", nt)
	m.set_shader_parameter("alb", Forme.tex("prato_a.jpg"))
	m.set_shader_parameter("nrm", Forme.tex("prato_n.png"))
	m.set_shader_parameter("orm", Forme.tex("prato_o.png"))
	return m


func _build_garden() -> void:
	Forme.mi(self, Forme.plane(80, 60), _ground_mat(), Vector3(0, 0, 0), Vector3.ZERO, Vector3.ONE, true)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1010
	# vialetto di ghiaia dalla porta della villa ai due bauli, con il cordolo di pietra
	var gravel: Material = Forme.mat("ghiaia", "sampietrini", {"uv1_triplanar": true, "uv1_scale": Vector3(1.5, 1.5, 1.5), "albedo_color": Color(1.0, 0.95, 0.85)})
	# ghiaia vera (Poly Haven, CC0, vedi CREDITI_ASSET.md): se manca resta quella di prima
	var gv := Pub.mat_ph("gravel_floor", {"uv1_triplanar": true, "uv1_scale": Vector3(0.8, 0.8, 0.8), "albedo_color": Color(0.82, 0.8, 0.78)}, Pub.CC0)
	if gv != null:
		gravel = gv
	var curb := Forme.mat("cordolo_pietra", "marmo", {"uv1_triplanar": true, "albedo_color": Color(0.8, 0.78, 0.72), "roughness": 0.7})
	Forme.mi(self, Forme.box(2.2, 0.03, 12.0), gravel, Vector3(0, 0.0, -2.5))
	Forme.mi(self, Forme.box(20.0, 0.03, 2.4), gravel, Vector3(0, 0.0, 5.0))
	for sx in [-1.15, 1.15]:
		Forme.mi(self, Forme.rbox(0.12, 0.08, 9.4, 0.03), curb, Vector3(sx, 0.03, -3.75))
	for sz in [3.75, 6.25]:
		Forme.mi(self, Forme.rbox(20.0, 0.08, 0.12, 0.03), curb, Vector3(0, 0.03, sz))
	# siepe tutto intorno, arrotondata e con le foglie vere (davanti e' bassa, cosi' non copre la vista)
	var hedge := Forme.mat("siepe_bosso", "fogliame", {"uv1_triplanar": true, "uv1_scale": Vector3(0.9, 0.9, 0.9), "albedo_color": Color(0.62, 0.8, 0.55), "roughness": 0.95})
	Forme.mi(self, Forme.rbox(0.9, 1.5, 17.0, 0.35), hedge, Vector3(-12.3, 0.75, -0.5))
	Forme.mi(self, Forme.rbox(0.9, 1.5, 17.0, 0.35), hedge, Vector3(12.3, 0.75, -0.5))
	Forme.mi(self, Forme.rbox(25.5, 0.6, 0.8, 0.25), hedge, Vector3(0, 0.3, 8.3))
	# bossi a palla lungo il vialetto
	for bz in [-7.0, -5.4, -0.2, 1.6]:
		for sx in [-1.65, 1.65]:
			Forme.mi(self, Forme.sphere(0.38, 14), hedge, Vector3(sx, 0.34, bz), Vector3(0, rng.randf() * 90.0, 0), Vector3(1, 0.9, 1))
	# cipressi oltre la siepe
	for i in 10:
		var side := -1.0 if i < 5 else 1.0
		var z := -8.0 + float(i % 5) * 4.0
		Arredo.cypress(self, Vector3(side * 13.6, 0, z), rng.randf_range(6.5, 7.5))
	# fontana con il putto (in mezzo: ci si gira attorno)
	var stone: Material = Forme.mat("pietra_fontana", "marmo", {"uv1_triplanar": true, "albedo_color": Color(0.82, 0.8, 0.74), "roughness": 0.6})
	var sv := Pub.mat_ph("marble_01", {"uv1_triplanar": true, "uv1_scale": Vector3(0.8, 0.8, 0.8), "albedo_color": Color(1.0, 0.97, 0.92)}, Pub.CC0)
	if sv != null:
		stone = sv
	var prof := Forme.pts([[0.0, 0.0], [1.52, 0.0], [1.56, 0.06], [1.5, 0.12], [1.52, 0.4], [1.58, 0.46], [1.55, 0.52], [1.4, 0.52], [1.38, 0.2], [0.0, 0.2]])
	Forme.mi(self, Forme.lathe("vasca_fontana2", prof, 48), stone, Vector3(0, 0, -1.2))
	var water := Forme.mat("acqua_fontana", "", {"albedo_color": Color(0.16, 0.3, 0.3), "roughness": 0.03, "metallic": 0.4, "clearcoat_enabled": true})
	Forme.mi(self, Forme.cyl(1.39, 1.39, 0.02, 48), water, Vector3(0, 0.4, -1.2))
	var col := Forme.pts([[0.0, 0.0], [0.34, 0.0], [0.34, 0.1], [0.24, 0.16], [0.2, 0.3], [0.17, 0.75], [0.26, 0.85], [0.55, 0.95], [0.6, 1.02], [0.5, 1.06], [0.2, 1.0], [0.0, 1.0]])
	Forme.mi(self, Forme.lathe("colonna_fontana", col, 32), stone, Vector3(0, 0.2, -1.2))
	Forme.mi(self, Forme.cyl(0.5, 0.5, 0.02, 24), water, Vector3(0, 1.21, -1.2))
	# il putto: sfere e capsule di marmo
	var putto := Node3D.new()
	putto.position = Vector3(0, 1.22, -1.2)
	putto.rotation_degrees = Vector3(0, 20, 0)
	add_child(putto)
	Forme.mi(putto, Forme.cyl(0.12, 0.14, 0.12, 16), stone, Vector3(0, 0.06, 0))
	Forme.mi(putto, Forme.sphere(0.14, 16), stone, Vector3(0, 0.28, 0), Vector3.ZERO, Vector3(1, 1.2, 0.9))
	Forme.mi(putto, Forme.sphere(0.1, 16), stone, Vector3(0, 0.5, 0.01))
	for sx in [-1.0, 1.0]:
		Forme.mi(putto, Forme.capsule(0.035, 0.18), stone, Vector3(sx * 0.13, 0.36, 0.04), Vector3(-40, 0, sx * 30.0))
		Forme.mi(putto, Forme.capsule(0.045, 0.2), stone, Vector3(sx * 0.06, 0.16, 0.06), Vector3(-70, 0, 0))
		Forme.mi(putto, Forme.sphere(0.07, 10), stone, Vector3(sx * 0.07, 0.36, -0.1), Vector3(0, sx * 30.0, 0), Vector3(1.4, 0.8, 0.3))
	var jet := Forme.mat("getto_acqua", "", {"albedo_color": Color(0.8, 0.92, 1.0, 0.45), "transparency": BaseMaterial3D.TRANSPARENCY_ALPHA, "roughness": 0.05, "emission_enabled": true, "emission": Color(0.5, 0.6, 0.7), "emission_energy_multiplier": 0.3})
	Forme.mi(self, Forme.tube("getto_putto", [Vector3(0, 1.75, -1.07), Vector3(0, 1.85, -0.85), Vector3(0, 1.6, -0.62), Vector3(0, 1.22, -0.55)], 0.02, 6), jet, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, false)
	obstacles.append({"p": Vector2(0, -1.2), "r": 1.55})
	# alberi veri
	for tp in [Vector2(-9.2, -5.2), Vector2(9.4, -4.6)]:
		var tv: Vector2 = tp
		Arredo.tree(self, Vector3(tv.x, 0, tv.y), 5.2, rng, Color(0.95, 1.0, 0.85))
		obstacles.append({"p": tv, "r": 0.5})
	# mobili gia' buttati sul prato: il divano e l'armadio (ci si gira attorno)
	var sofa := Forme.mat("divano_zio", "tessuto_divano", {"albedo_color": Color(0.62, 0.45, 0.25), "uv1_triplanar": true, "uv1_scale": Vector3(1.5, 1.5, 1.5)})
	var wood := Forme.mat("piedi_divano", "noce", {"uv1_triplanar": true, "uv1_scale": Vector3(3, 3, 3)})
	var sofa_n := Node3D.new()
	sofa_n.position = Vector3(-4.8, 0, -3.6)
	sofa_n.rotation_degrees = Vector3(0, 18, 0)
	add_child(sofa_n)
	Forme.mi(sofa_n, Forme.rbox(2.0, 0.25, 0.9, 0.06), sofa, Vector3(0, 0.22, 0))
	for k in 3:
		Forme.mi(sofa_n, Forme.rbox(0.6, 0.16, 0.7, 0.07), sofa, Vector3(-0.62 + float(k) * 0.62, 0.42, 0.06), Vector3(0, 0, [2.0, -1.0, 4.0][k]))
		Forme.mi(sofa_n, Forme.rbox(0.6, 0.48, 0.2, 0.09), sofa, Vector3(-0.62 + float(k) * 0.62, 0.68, -0.3), Vector3(-12, 0, [0.0, 3.0, -2.0][k]))
	Forme.mi(sofa_n, Forme.rbox(2.0, 0.6, 0.18, 0.06), sofa, Vector3(0, 0.55, -0.4))
	for sx in [-1.0, 1.0]:
		Forme.mi(sofa_n, Forme.rbox(0.22, 0.42, 0.9, 0.1), sofa, Vector3(sx * 0.98, 0.45, 0))
		for sz in [-0.35, 0.35]:
			Forme.mi(sofa_n, Forme.cyl(0.03, 0.02, 0.1, 8), wood, Vector3(sx * 0.9, 0.05, sz))
	# il centrino sul bracciolo, ovviamente
	Forme.mi(sofa_n, Forme.cyl(0.14, 0.14, 0.005, 16), Forme.mat("centrino", "", {"albedo_color": Color(0.97, 0.95, 0.9)}), Vector3(0.98, 0.67, 0.1))
	obstacles.append({"p": Vector2(-5.3, -3.75), "r": 0.6})
	obstacles.append({"p": Vector2(-4.3, -3.45), "r": 0.6})
	var noce := Forme.mat("armadio_zio", "noce", {"uv1_triplanar": true, "clearcoat_enabled": true, "clearcoat": 0.4})
	var brass := Forme.mat("ottone", "", {"albedo_color": Color(0.85, 0.65, 0.3), "metallic": 1.0, "roughness": 0.25})
	var arm_n := Node3D.new()
	arm_n.position = Vector3(4.8, 0, -3.9)
	arm_n.rotation_degrees = Vector3(0, -12, 0)
	add_child(arm_n)
	Forme.mi(arm_n, Forme.rbox(1.4, 2.0, 0.62, 0.02), noce, Vector3(0, 1.05, 0))
	Forme.mi(arm_n, Forme.rbox(1.52, 0.12, 0.72, 0.03), noce, Vector3(0, 2.1, 0))
	Forme.mi(arm_n, Forme.rbox(1.46, 0.08, 0.68, 0.02), noce, Vector3(0, 0.08, 0))
	for sx in [-0.62, 0.62]:
		Forme.mi(arm_n, Forme.cyl(0.04, 0.05, 0.08, 10), noce, Vector3(sx, 0.02, 0.25))
	# anta chiusa con la cornice e lo specchio, anta aperta
	Forme.mi(arm_n, Forme.rbox(0.6, 1.7, 0.02, 0.01), noce, Vector3(-0.35, 1.08, 0.315))
	var mirror := Forme.mat("specchio", "", {"albedo_color": Color(0.8, 0.85, 0.9), "metallic": 1.0, "roughness": 0.05})
	Forme.mi(arm_n, Forme.rbox(0.44, 1.3, 0.01, 0.004), mirror, Vector3(-0.35, 1.1, 0.33))
	Forme.mi(arm_n, Forme.sphere(0.025, 8), brass, Vector3(-0.1, 1.05, 0.34))
	var door := Node3D.new()
	door.position = Vector3(0.68, 1.08, 0.31)
	door.rotation_degrees = Vector3(0, -65, 0)
	arm_n.add_child(door)
	Forme.mi(door, Forme.rbox(0.66, 1.7, 0.03, 0.01), noce, Vector3(-0.33, 0, 0))
	Forme.mi(door, Forme.sphere(0.025, 8), brass, Vector3(-0.6, -0.03, 0.03))
	# dentro: le grucce vuote (qualcuno e' gia' passato)
	var dark := Forme.mat("interno_armadio", "", {"albedo_color": Color(0.08, 0.05, 0.03)})
	Forme.mi(arm_n, Forme.box(0.62, 1.66, 0.02), dark, Vector3(0.33, 1.08, 0.305))
	obstacles.append({"p": Vector2(4.8, -3.9), "r": 0.85})
	# nani da giardino (decorazione: il cugino li ha gia' prenotati tutti)
	var red := Forme.mat("cappello_nano", "", {"albedo_color": Color(0.85, 0.1, 0.1), "roughness": 0.35, "clearcoat_enabled": true})
	var beard := Forme.mat("barba_nano", "", {"albedo_color": Color(0.95, 0.95, 0.92), "roughness": 0.7})
	var blue := Forme.mat("giacca_nano", "", {"albedo_color": Color(0.15, 0.3, 0.7), "roughness": 0.35, "clearcoat_enabled": true})
	var skin := Forme.mat("faccia_nano", "", {"albedo_color": Color(0.95, 0.75, 0.6), "roughness": 0.4})
	var boots := Forme.mat("stivali_nano", "", {"albedo_color": Color(0.25, 0.15, 0.08), "roughness": 0.4})
	var body_p := Forme.pts([[0.0, 0.0], [0.15, 0.0], [0.17, 0.08], [0.15, 0.2], [0.11, 0.3], [0.0, 0.32]])
	var hat_p := Forme.pts([[0.0, 0.0], [0.11, 0.0], [0.1, 0.06], [0.06, 0.18], [0.02, 0.3], [0.0, 0.32]])
	for gp in [Vector3(-10.6, 0, -1.0), Vector3(10.7, 0, 1.2), Vector3(-2.2, 0, -7.0), Vector3(2.4, 0, -7.1)]:
		var g := Node3D.new()
		g.position = gp
		g.rotation.y = rng.randf() * TAU
		add_child(g)
		Forme.mi(g, Forme.lathe("corpo_nano", body_p, 16), blue, Vector3(0, 0.04, 0))
		Forme.mi(g, Forme.rbox(0.28, 0.04, 0.24, 0.015), Forme.mat("cintura_nano", "", {"albedo_color": Color(0.1, 0.07, 0.05)}), Vector3(0, 0.2, 0))
		for sx in [-0.07, 0.07]:
			Forme.mi(g, Forme.sphere(0.06, 10), boots, Vector3(sx, 0.04, 0.04), Vector3.ZERO, Vector3(1, 0.7, 1.5))
			Forme.mi(g, Forme.capsule(0.035, 0.16), blue, Vector3(sx * 2.0, 0.24, 0.05), Vector3(-30, 0, sx * 200.0))
		Forme.mi(g, Forme.sphere(0.1, 14), skin, Vector3(0, 0.42, 0))
		Forme.mi(g, Forme.sphere(0.03, 8), Forme.mat("naso_nano", "", {"albedo_color": Color(0.95, 0.55, 0.5), "roughness": 0.4}), Vector3(0, 0.42, 0.1))
		Forme.mi(g, Forme.sphere(0.1, 12), beard, Vector3(0, 0.35, 0.05), Vector3.ZERO, Vector3(1.0, 1.3, 0.75))
		Forme.mi(g, Forme.lathe("cappello_nano", hat_p, 16), red, Vector3(0, 0.47, -0.01), Vector3(-12, 0, 0))


func _build_villa() -> void:
	var wall: Material = Forme.mat("villa_intonaco", "intonaco", {"uv1_triplanar": true, "uv1_scale": Vector3(0.3, 0.3, 0.3), "albedo_color": Color(0.95, 0.78, 0.55)})
	var wv := Pub.mat_ph("white_stucco", {"uv1_triplanar": true, "uv1_scale": Vector3(0.3, 0.3, 0.3), "albedo_color": Color(1.05, 0.85, 0.6)}, Pub.CC0)
	if wv != null:
		wall = wv
	var trim := Forme.mat("villa_cornici", "marmo", {"uv1_triplanar": true, "uv1_scale": Vector3(0.6, 0.6, 0.6), "albedo_color": Color(0.96, 0.94, 0.88), "roughness": 0.7})
	var tiles := Forme.mat("tegole", "mattoni", {"albedo_color": Color(0.85, 0.45, 0.32), "uv1_triplanar": true, "uv1_scale": Vector3(0.6, 0.6, 0.6)})
	var shutter := Forme.mat("persiana_verde", "persiana", {"albedo_color": Color(0.35, 0.6, 0.4)})
	var glass := Forme.mat("vetro_villa", "", {"albedo_color": Color(0.06, 0.08, 0.1), "roughness": 0.05, "metallic": 0.7})
	var curtain := Forme.mat("tenda_villa", "lino", {"albedo_color": Color(0.95, 0.9, 0.8)})
	var door_m := Forme.mat("portone_villa", "portone", {})
	var iron := Forme.mat("ferro_battuto", "", {"albedo_color": Color(0.08, 0.08, 0.08), "metallic": 1.0, "roughness": 0.45})
	Forme.mi(self, Forme.box(26.0, 7.5, 3.0), wall, Vector3(0, 3.75, -10.0))
	# zoccolo di pietra, cantonali, marcapiano, cornicione
	Forme.mi(self, Forme.rbox(26.2, 0.6, 3.2, 0.04), trim, Vector3(0, 0.3, -10.0))
	for sx in [-12.85, 12.85]:
		for k in 9:
			var long := k % 2 == 0
			Forme.mi(self, Forme.rbox(0.7 if long else 0.45, 0.42, 0.12, 0.03), trim, Vector3(sx - signf(sx) * (0.25 if long else 0.12), 0.85 + float(k) * 0.72, -8.45))
	Forme.mi(self, Forme.rbox(26.2, 0.22, 0.22, 0.05), trim, Vector3(0, 3.5, -8.45))
	Forme.mi(self, Forme.rbox(26.6, 0.4, 3.7, 0.1), trim, Vector3(0, 7.6, -10.0))
	Forme.mi(self, Forme.rbox(26.4, 0.18, 0.3, 0.06), trim, Vector3(0, 7.32, -8.4))
	# tetto a falde con le tegole e i comignoli
	Forme.mi(self, Forme.box(27.0, 0.25, 3.0), tiles, Vector3(0, 8.3, -9.3), Vector3(-28, 0, 0))
	Forme.mi(self, Forme.box(27.0, 0.25, 3.0), tiles, Vector3(0, 8.3, -11.4), Vector3(28, 0, 0))
	for cx in [-7.5, 6.0]:
		Forme.mi(self, Forme.rbox(0.7, 1.4, 0.7, 0.04), wall, Vector3(cx, 9.0, -10.4))
		Forme.mi(self, Forme.rbox(0.9, 0.12, 0.9, 0.03), trim, Vector3(cx, 9.75, -10.4))
	# grondaia
	Forme.mi(self, Forme.cyl(0.07, 0.07, 26.6, 10), Forme.mat("rame", "", {"albedo_color": Color(0.7, 0.42, 0.25), "metallic": 1.0, "roughness": 0.35}), Vector3(0, 7.85, -8.05), Vector3(0, 0, 90))
	for wx in [-8.0, -4.0, 4.0, 8.0]:
		for floor_y in [1.9, 5.3]:
			var x: float = wx
			var y: float = floor_y
			# vano scuro con la tenda, vetri a croce, cornice di pietra con il timpano
			Forme.mi(self, Forme.box(1.1, 1.5, 0.1), glass, Vector3(x, y, -8.47))
			Forme.mi(self, Forme.quad(1.0, 1.1), curtain, Vector3(x, y + 0.15, -8.52), Vector3.ZERO, Vector3.ONE, false)
			Forme.mi(self, Forme.rbox(0.05, 1.45, 0.04, 0.01), trim, Vector3(x, y, -8.4))
			Forme.mi(self, Forme.rbox(1.05, 0.05, 0.04, 0.01), trim, Vector3(x, y + 0.25, -8.4))
			for sx in [-0.62, 0.62]:
				Forme.mi(self, Forme.rbox(0.16, 1.7, 0.16, 0.03), trim, Vector3(x + sx, y, -8.42))
			Forme.mi(self, Forme.rbox(1.45, 0.14, 0.3, 0.03), trim, Vector3(x, y - 0.84, -8.38))
			Forme.mi(self, Forme.rbox(1.5, 0.12, 0.26, 0.03), trim, Vector3(x, y + 0.88, -8.4))
			Forme.mi(self, Forme.box(1.4, 0.12, 0.2), trim, Vector3(x - 0.36, y + 1.05, -8.42), Vector3(0, 0, 14))
			Forme.mi(self, Forme.box(1.4, 0.12, 0.2), trim, Vector3(x + 0.36, y + 1.05, -8.42), Vector3(0, 0, -14))
			# una persiana aperta e una storta: si vede che c'e' gente che svuota casa
			var sh1 := Node3D.new()
			sh1.position = Vector3(x - 0.7, y, -8.36)
			sh1.rotation_degrees = Vector3(0, 165, 0)
			add_child(sh1)
			Forme.mi(sh1, Forme.rbox(0.56, 1.5, 0.05, 0.01), shutter, Vector3(0.28, 0, 0))
			var sh2 := Node3D.new()
			sh2.position = Vector3(x + 0.7, y, -8.36)
			sh2.rotation_degrees = Vector3(0, 20 + (wx + floor_y) * 3.0, 4)
			add_child(sh2)
			Forme.mi(sh2, Forme.rbox(0.56, 1.5, 0.05, 0.01), shutter, Vector3(0.28, 0, 0))
	# portale: gradini, colonne, portone con l'arco
	for k in 3:
		Forme.mi(self, Forme.rbox(3.6 - float(k) * 0.4, 0.15, 1.2 - float(k) * 0.3, 0.03), trim, Vector3(0, 0.075 + float(k) * 0.15, -7.95 - float(k) * 0.15))
	Forme.mi(self, Forme.box(1.8, 2.8, 0.1), door_m, Vector3(0, 1.85, -8.46))
	var shaft := Forme.pts([[0.0, 0.0], [0.24, 0.0], [0.24, 0.12], [0.18, 0.2], [0.16, 2.7], [0.22, 2.78], [0.26, 2.9], [0.0, 2.9]])
	for sx in [-1.35, 1.35]:
		Forme.mi(self, Forme.lathe("colonna_villa", shaft, 24), trim, Vector3(sx, 0.45, -8.2))
	Forme.mi(self, Forme.rbox(3.4, 0.3, 0.6, 0.05), trim, Vector3(0, 3.45, -8.2))
	# balcone sopra il portone con la balaustra
	Forme.mi(self, Forme.rbox(3.6, 0.2, 1.1, 0.05), trim, Vector3(0, 3.7, -8.0))
	var bal := Forme.pts([[0.0, 0.0], [0.07, 0.0], [0.07, 0.05], [0.04, 0.1], [0.08, 0.3], [0.04, 0.48], [0.07, 0.52], [0.07, 0.58], [0.0, 0.58]])
	for k in 15:
		Forme.mi(self, Forme.lathe("balaustro", bal, 12), trim, Vector3(-1.6 + float(k) * 0.228, 3.8, -7.55))
	for k in 2:
		Forme.mi(self, Forme.lathe("balaustro", bal, 12), trim, Vector3(-1.65 + float(k) * 3.3, 3.8, -8.0))
	Forme.mi(self, Forme.rbox(3.6, 0.1, 0.18, 0.03), trim, Vector3(0, 4.43, -7.55))
	Forme.mi(self, Forme.box(1.2, 2.0, 0.1), glass, Vector3(0, 4.8, -8.47))
	Forme.mi(self, Forme.quad(1.1, 1.8), curtain, Vector3(0, 4.85, -8.52), Vector3.ZERO, Vector3.ONE, false)
	# vasi con i limoni ai lati del portone
	var pot := Forme.mat("vaso_cotto_grande", "", {"albedo_color": Color(0.72, 0.36, 0.22), "roughness": 0.85})
	var vp := Forme.pts([[0.0, 0.0], [0.25, 0.0], [0.36, 0.5], [0.42, 0.56], [0.42, 0.64], [0.34, 0.64], [0.0, 0.6]])
	var lemon := Forme.mat("limone", "", {"albedo_color": Color(1.0, 0.85, 0.1), "roughness": 0.4})
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	for sx in [-2.4, 2.4]:
		Forme.mi(self, Forme.lathe("vaso_limone", vp, 24), pot, Vector3(sx, 0, -7.7))
		var lt := Arredo.tree(self, Vector3(sx, 0.55, -7.7), 1.6, rng, Color(0.9, 1.0, 0.8))
		for k in 6:
			var a := float(k) / 6.0 * TAU
			Forme.mi(lt, Forme.sphere(0.05, 8), lemon, Vector3(cos(a) * 0.32, 1.3 + sin(a * 2.0) * 0.15, sin(a) * 0.32), Vector3.ZERO, Vector3(1, 1.25, 1))
	# lanterne ai lati del portone
	var lampm := Forme.mat("lanterna_vetro", "", {"albedo_color": Color(1, 0.9, 0.6), "emission_enabled": true, "emission": Color(1, 0.8, 0.45), "emission_energy_multiplier": 1.5})
	for sx in [-1.8, 1.8]:
		Forme.mi(self, Forme.tube("braccio_lanterna", [Vector3(0, 0, 0), Vector3(0, 0.1, 0.2), Vector3(0, 0.05, 0.3)], 0.02, 6), iron, Vector3(sx, 2.6, -8.45))
		Forme.mi(self, Forme.cyl(0.08, 0.1, 0.25, 6), lampm, Vector3(sx, 2.5, -8.12))
		Forme.mi(self, Forme.cyl(0.0, 0.14, 0.12, 6), iron, Vector3(sx, 2.68, -8.12))
	# striscione e cartello sulla porta
	var cloth := Forme.mat("striscione", "lino", {"albedo_color": Color(0.96, 0.95, 0.9), "roughness": 0.9, "cull_mode": BaseMaterial3D.CULL_DISABLED})
	var secs := []
	for k in 2:
		var rr := PackedVector3Array()
		for i in 21:
			var u := float(i) / 20.0
			rr.append(Vector3(-3.5 + u * 7.0, 6.2 + float(k) * 0.8 - sin(u * PI) * 0.15, -8.4 + sin(u * PI * 5.0) * 0.03))
		secs.append(rr)
	Forme.mi(self, Forme.loft("", secs, false, false, 1.0), cloth)
	for sx in [-3.5, 3.5]:
		Forme.mi(self, Forme.tube("", [Vector3(sx, 7.0, -8.4), Vector3(sx * 1.05, 7.25, -8.42)], 0.012, 4), iron)
	var l := Label3D.new()
	Forme.put(l, {"text": "CI MANCHERAI ZIO GINO  ·  SGOMBERO ORE 15", "font_size": 72, "pixel_size": 0.009, "modulate": Color(0.15, 0.1, 0.1), "outline_size": 0, "shaded": true})
	l.position = Vector3(0, 6.5, -8.34)
	add_child(l)
	var l2 := Label3D.new()
	Forme.put(l2, {"text": "CHI PRIMA ARRIVA...", "font_size": 48, "pixel_size": 0.008, "modulate": Color(0.85, 0.15, 0.12), "outline_size": 8, "outline_modulate": Color(1, 1, 1)})
	l2.position = Vector3(0, 3.15, -7.88)
	add_child(l2)


func _car(pos: Vector3, rot_y: float, body_col: Color, key: String, label: String, lab_col: Color) -> void:
	var n := Node3D.new()
	n.position = pos
	n.rotation.y = rot_y
	add_child(n)
	# la macchina vera (Auto3D: il davanti e' verso -Z), girata con il baule verso il centro del prato
	var car := Auto3D.build(n, body_col, {"targa": tr("EREDE %s") % ("01" if key == "tua" else "99")})
	car.rotation.y = PI * 0.5
	# portellone aperto
	var hatch := Node3D.new()
	hatch.position = Vector3(0, Auto3D.ROOF - 0.02, Auto3D.RW0)
	hatch.rotation_degrees = Vector3(-62, 0, 0)
	car.add_child(hatch)
	var paint := Auto3D.paint(body_col)
	Forme.mi(hatch, Forme.rbox(1.42, 0.04, 0.82, 0.02), paint, Vector3(0, 0, 0.41))
	Forme.mi(hatch, Forme.rbox(1.2, 0.01, 0.5, 0.02), Forme.mat("auto_vetro", "", {}), Vector3(0, 0.022, 0.32))
	for sx in [-0.55, 0.55]:
		Forme.mi(car, Forme.tube("", [Vector3(sx, 1.05, 1.62), Vector3(sx, Auto3D.ROOF - 0.04, Auto3D.RW0 + 0.3)], 0.012, 6), Forme.mat("pistone", "", {"albedo_color": Color(0.7, 0.7, 0.72), "metallic": 0.9, "roughness": 0.3}))
	# il portapacchi con la roba del trasloco legata con lo spago
	var rack := Forme.mat("portapacchi", "", {"albedo_color": Color(0.1, 0.1, 0.1), "metallic": 0.6, "roughness": 0.4})
	for sx in [-0.55, 0.55]:
		Forme.mi(car, Forme.rbox(0.05, 0.06, 1.3, 0.02), rack, Vector3(sx, Auto3D.ROOF + 0.03, 0.35))
	var cardboard := Forme.mat("cartone", "cartellina", {"albedo_color": Color(0.78, 0.6, 0.4)})
	Forme.mi(car, Forme.rbox(0.7, 0.4, 0.55, 0.02), cardboard, Vector3(-0.2, Auto3D.ROOF + 0.26, 0.1), Vector3(0, 8, 0))
	Forme.mi(car, Forme.rbox(0.55, 0.3, 0.45, 0.02), cardboard, Vector3(0.25, Auto3D.ROOF + 0.21, 0.65), Vector3(0, -10, 0))
	var lb := Label3D.new()
	Forme.put(lb, {"text": label, "font_size": 56, "pixel_size": 0.0065, "billboard": BaseMaterial3D.BILLBOARD_ENABLED, "modulate": lab_col,
		"outline_size": 16, "outline_modulate": Color(0, 0, 0, 0.85), "no_depth_test": true})
	lb.position = pos + Vector3(0, 2.6, 0)
	add_child(lb)


func _build_cars() -> void:
	_car(Vector3(-9.9, 0, 5.0), 0.0, Color(0.92, 0.92, 0.9), "tua", "IL TUO BAULE", Color(1.0, 0.65, 0.25))
	_car(Vector3(9.9, 0, 5.0), PI, Color(0.12, 0.28, 0.2), "zia", "BAULE DELLA ZIA", Color(0.85, 0.55, 1.0))
	for p in [Vector2(-10.6, 5.0), Vector2(-9.2, 5.0), Vector2(10.6, 5.0), Vector2(9.2, 5.0)]:
		obstacles.append({"p": p, "r": 0.95})
	my_ring = _ring(MY_TRUNK, Color(1.0, 0.6, 0.2))
	zia_ring = _ring(ZIA_TRUNK, Color(0.75, 0.4, 1.0))


func _ring(p: Vector2, col: Color) -> MeshInstance3D:
	var m := Forme.mat("zona_%s" % col.to_html(), "", {"shading_mode": BaseMaterial3D.SHADING_MODE_UNSHADED, "transparency": BaseMaterial3D.TRANSPARENCY_ALPHA,
		"albedo_color": Color(col.r, col.g, col.b, 0.55)})
	var tm := TorusMesh.new()
	tm.inner_radius = DROP_R - 0.12
	tm.outer_radius = DROP_R
	tm.rings = 48
	return Forme.mi(self, tm, m, Vector3(p.x, 0.04, p.y), Vector3.ZERO, Vector3(1.0, 0.05, 1.0), false)


# ------------------------------------------------------------ l'eredita' (gli oggetti)

func _make_item_mesh(kind: String) -> Node3D:
	var n := Node3D.new()
	var gold := Forme.mat("oro_eredita", "", {"albedo_color": Color(0.95, 0.75, 0.3), "metallic": 1.0, "roughness": 0.22})
	var white := Forme.mat("porcellana", "", {"albedo_color": Color(0.97, 0.96, 0.93), "roughness": 0.15, "clearcoat_enabled": true})
	match kind:
		"dentiera":
			var gum := Forme.mat("gengive", "", {"albedo_color": Color(0.9, 0.42, 0.45), "roughness": 0.3})
			var tm := TorusMesh.new()
			tm.inner_radius = 0.12
			tm.outer_radius = 0.2
			Forme.mi(n, tm, gum, Vector3(0, 0.08, 0), Vector3.ZERO, Vector3(1.0, 0.6, 0.8))
			for i in 9:
				var a := PI * (0.05 + 0.9 * float(i) / 8.0)
				Forme.mi(n, Forme.box(0.055, 0.07, 0.04), gold if i == 3 or i == 6 else white, Vector3(cos(a) * 0.17, 0.13, sin(a) * 0.14), Vector3(0, -rad_to_deg(a) + 90, 0))
		"rolex":
			Forme.mi(n, Forme.cyl(0.13, 0.13, 0.05, 24), gold, Vector3(0, 0.06, 0))
			Forme.mi(n, Forme.cyl(0.105, 0.105, 0.052, 24), Forme.mat("quadrante", "", {"albedo_color": Color(0.1, 0.2, 0.15), "metallic": 0.4}), Vector3(0, 0.062, 0))
			Forme.mi(n, Forme.box(0.12, 0.03, 0.5), gold, Vector3(0, 0.03, 0))
		"piatti":
			var rim := Forme.mat("bordo_oro_piatti", "", {"albedo_color": Color(0.2, 0.3, 0.75), "roughness": 0.2})
			for i in 7:
				Forme.mi(n, Forme.cyl(0.26, 0.18, 0.035, 28), white, Vector3(0, 0.02 + i * 0.04, 0))
				Forme.mi(n, Forme.cyl(0.265, 0.265, 0.008, 28), rim, Vector3(0, 0.035 + i * 0.04, 0))
			Forme.mi(n, Forme.cyl(0.08, 0.06, 0.1, 16), white, Vector3(0.05, 0.36, 0))
		"tv":
			var plastic := Forme.mat("tv_legno", "noce", {"uv1_triplanar": true})
			Forme.mi(n, Forme.box(0.7, 0.55, 0.55), plastic, Vector3(0, 0.28, 0))
			Forme.mi(n, Forme.box(0.52, 0.4, 0.02), Forme.mat("tubo_catodico", "", {"albedo_color": Color(0.15, 0.2, 0.18), "emission_enabled": true, "emission": Color(0.25, 0.35, 0.3), "emission_energy_multiplier": 0.5, "roughness": 0.1}), Vector3(-0.04, 0.3, 0.28))
			for sx in [-1.0, 1.0]:
				Forme.mi(n, Forme.cyl(0.008, 0.008, 0.45, 6), gold, Vector3(sx * 0.12, 0.72, -0.1), Vector3(0, 0, sx * -30.0))
		"quadro":
			Forme.mi(n, Forme.box(0.62, 0.76, 0.05), gold, Vector3(0, 0.4, 0), Vector3(-12, 0, 0))
			Forme.mi(n, Forme.quad(0.5, 0.64), Forme.mat("foto_zio", "zio_gino", {"roughness": 0.4}), Vector3(0, 0.405, 0.03), Vector3(-12, 0, 0))
		"grappa":
			var glass := Forme.mat("vetro_grappa", "", {"albedo_color": Color(0.85, 0.75, 0.4, 0.55), "transparency": BaseMaterial3D.TRANSPARENCY_ALPHA, "roughness": 0.05, "metallic": 0.2})
			var prof := Forme.pts([[0.0, 0.0], [0.08, 0.0], [0.085, 0.02], [0.085, 0.28], [0.03, 0.38], [0.025, 0.48], [0.0, 0.48]])
			Forme.mi(n, Forme.lathe("bottiglia_grappa", prof, 20), glass)
			Forme.mi(n, Forme.cyl(0.087, 0.087, 0.12, 20), Forme.mat("etichetta_grappa", "", {"albedo_color": Color(0.95, 0.92, 0.8)}), Vector3(0, 0.16, 0))
			Forme.mi(n, Forme.cyl(0.03, 0.03, 0.05, 12), Forme.mat("tappo", "legno", {}), Vector3(0, 0.5, 0))
		"gatto":
			var fur := Forme.mat("pelo_gatto", "pile", {"albedo_color": Color(0.95, 0.55, 0.2), "uv1_triplanar": true, "uv1_scale": Vector3(6, 6, 6)})
			Forme.mi(n, Forme.capsule(0.13, 0.5), fur, Vector3(0, 0.2, 0), Vector3(90, 0, 0))
			Forme.mi(n, Forme.sphere(0.12, 16), fur, Vector3(0, 0.33, 0.27))
			for sx in [-1.0, 1.0]:
				Forme.mi(n, Forme.cyl(0.0, 0.05, 0.08, 4), fur, Vector3(sx * 0.06, 0.45, 0.27), Vector3(0, 0, sx * -15.0))
				Forme.mi(n, Forme.sphere(0.018, 8), Forme.mat("occhi_gatto", "", {"albedo_color": Color(0.5, 0.9, 0.2), "emission_enabled": true, "emission": Color(0.3, 0.6, 0.1)}), Vector3(sx * 0.045, 0.35, 0.38))
				for sz in [-0.15, 0.15]:
					Forme.mi(n, Forme.cyl(0.035, 0.03, 0.12, 8), fur, Vector3(sx * 0.08, 0.06, sz))
			Forme.mi(n, Forme.cyl(0.025, 0.02, 0.38, 8), fur, Vector3(0, 0.38, -0.33), Vector3(-35, 0, 0))
		"lampadario":
			var murano := Forme.mat("murano", "", {"albedo_color": Color(0.9, 0.35, 0.6, 0.75), "transparency": BaseMaterial3D.TRANSPARENCY_ALPHA, "roughness": 0.05, "metallic": 0.1})
			var murano2 := Forme.mat("murano2", "", {"albedo_color": Color(0.3, 0.7, 0.9, 0.75), "transparency": BaseMaterial3D.TRANSPARENCY_ALPHA, "roughness": 0.05})
			Forme.mi(n, Forme.sphere(0.13, 16), murano, Vector3(0, 0.3, 0))
			for i in 6:
				var a := float(i) / 6.0 * TAU
				Forme.mi(n, Forme.cyl(0.015, 0.015, 0.3, 6), gold, Vector3(cos(a) * 0.15, 0.3, sin(a) * 0.15), Vector3(0, -rad_to_deg(a), 90))
				Forme.mi(n, Forme.cyl(0.0, 0.07, 0.16, 10), murano2 if i % 2 == 0 else murano, Vector3(cos(a) * 0.3, 0.38, sin(a) * 0.3))
			Forme.mi(n, Forme.cyl(0.02, 0.02, 0.3, 6), gold, Vector3(0, 0.5, 0))
		"schedina":
			Forme.mi(n, Forme.box(0.34, 0.01, 0.22), Forme.mat("schedina_carta", "", {"albedo_color": Color(0.98, 0.9, 0.55)}), Vector3(0, 0.03, 0), Vector3(0, 15, 3))
			var lx := Label3D.new()
			Forme.put(lx, {"text": "1 X 2\n1 1 X", "font_size": 32, "pixel_size": 0.004, "modulate": Color(0.8, 0.1, 0.1), "outline_size": 0})
			lx.position = Vector3(0, 0.045, 0)
			lx.rotation_degrees = Vector3(-90, 15, 0)
			n.add_child(lx)
		"btp":
			var paper := Forme.mat("pergamena", "", {"albedo_color": Color(0.95, 0.9, 0.75), "roughness": 0.8})
			Forme.mi(n, Forme.cyl(0.07, 0.07, 0.5, 16), paper, Vector3(0, 0.07, 0), Vector3(0, 0, 90))
			Forme.mi(n, Forme.cyl(0.075, 0.075, 0.05, 16), Forme.mat("nastro_rosso", "", {"albedo_color": Color(0.8, 0.1, 0.12)}), Vector3(0, 0.07, 0), Vector3(0, 0, 90))
			Forme.mi(n, Forme.cyl(0.04, 0.04, 0.02, 12), Forme.mat("ceralacca", "", {"albedo_color": Color(0.6, 0.05, 0.05), "roughness": 0.3}), Vector3(0, 0.07, 0.075), Vector3(90, 0, 0))
		"moka":
			var alu := Forme.mat("alluminio_moka", "", {"albedo_color": Color(0.75, 0.75, 0.77), "metallic": 1.0, "roughness": 0.3})
			var prof := Forme.pts([[0.0, 0.0], [0.15, 0.0], [0.12, 0.2], [0.11, 0.22], [0.14, 0.24], [0.11, 0.48], [0.12, 0.5], [0.0, 0.52]])
			Forme.mi(n, Forme.lathe("moka_12", prof, 8), alu)
			Forme.mi(n, Forme.box(0.04, 0.22, 0.05), Forme.mat("manico_moka", "", {"albedo_color": Color(0.05, 0.05, 0.05)}), Vector3(0, 0.35, -0.17))
	n.scale = Vector3.ONE * 1.9        # un po' piu' grandi del vero: si devono vedere dall'alto
	return n


func _spawn_item(from: Vector3, to: Vector2, flight: float) -> Dictionary:
	if item_deck.is_empty():
		item_deck = range(ITEMS.size())
		item_deck.shuffle()
	var idx: int = item_deck.pop_back()
	var data: Array = ITEMS[idx]
	item_id += 1
	var node := _make_item_mesh(str(data[3]))
	add_child(node)
	var lb := Label3D.new()
	Forme.put(lb, {"text": "%s\n%s" % [data[0], _euro(int(data[1]))], "font_size": 44, "pixel_size": 0.0072, "billboard": BaseMaterial3D.BILLBOARD_ENABLED,
		"no_depth_test": true, "modulate": Color(1, 0.97, 0.88), "outline_size": 12, "outline_modulate": Color(0, 0, 0, 0.9)})
	add_child(lb)
	var glow := _glow_ring()
	var it := {"id": item_id, "name": data[0], "val": int(data[1]), "w": float(data[2]), "kind": data[3], "node": node, "label": lb, "glow": glow,
		"p": to, "state": "ground", "wanted": false, "glow_mat": glow.material_override, "wander": Vector2.ZERO, "wander_t": 0.0}
	if flight > 0.0:
		it["state"] = "air"
		it["pos3"] = from
		var d := Vector3(to.x, 0.0, to.y) - from
		var v := Vector3(d.x / flight, 0.0, d.z / flight)
		v.y = (0.0 - from.y) / flight + 0.5 * 9.8 * flight
		it["vel"] = v
		it["shadow"] = Forme.mi(self, Forme.cyl(0.35, 0.35, 0.004, 20), _shadow_mat(), Vector3(to.x, 0.015, to.y), Vector3.ZERO, Vector3.ONE, false)
		node.position = from
	else:
		node.position = Vector3(to.x, 0.0, to.y)
	items.append(it)
	return it


func _glow_ring() -> MeshInstance3D:
	var m := Forme.mat("alone_oggetto", "", {"shading_mode": BaseMaterial3D.SHADING_MODE_UNSHADED, "transparency": BaseMaterial3D.TRANSPARENCY_ALPHA,
		"albedo_color": Color(1.0, 0.95, 0.7, 0.5)})
	var tm := TorusMesh.new()
	tm.inner_radius = 0.52
	tm.outer_radius = 0.62
	tm.rings = 32
	return Forme.mi(self, tm, m, Vector3.ZERO, Vector3.ZERO, Vector3(1.0, 0.05, 1.0), false)


func _wish_mat() -> StandardMaterial3D:
	return Forme.mat("alone_mamma", "", {"shading_mode": BaseMaterial3D.SHADING_MODE_UNSHADED, "transparency": BaseMaterial3D.TRANSPARENCY_ALPHA,
		"albedo_color": Color(1.0, 0.75, 0.1, 0.85)})


func _euro(k: int) -> String:
	if TranslationServer.get_locale().begins_with("en"):
		return "€%d,000" % k
	return "%d.000 €" % k


func _shadow_mat() -> StandardMaterial3D:
	if _shadow_m == null:
		_shadow_m = StandardMaterial3D.new()
		Forme.put(_shadow_m, {"shading_mode": BaseMaterial3D.SHADING_MODE_UNSHADED, "transparency": BaseMaterial3D.TRANSPARENCY_ALPHA,
			"albedo_color": Color(0.03, 0.05, 0.02, 0.5)})
	return _shadow_m


func _free_spot() -> Vector2:
	for tries in 40:
		var p := Vector2(rng.randf_range(AREA.position.x + 1.2, AREA.end.x - 1.2), rng.randf_range(AREA.position.y + 1.0, 3.2))
		var ok := true
		for o in obstacles:
			if p.distance_to(o["p"]) < float(o["r"]) + 0.8:
				ok = false
				break
		for it in items:
			if it["state"] == "ground" and p.distance_to(it["p"]) < 1.6:
				ok = false
				break
		if ok and p.distance_to(MY_TRUNK) > 3.0 and p.distance_to(ZIA_TRUNK) > 3.0:
			return p
	return Vector2(rng.randf_range(-6, 6), rng.randf_range(-6, 2))


func _free_items() -> Array:
	var out: Array = []
	for it in items:
		if it["state"] == "ground":
			out.append(it)
	return out


# ------------------------------------------------------------ movimento

func _collide(p: Vector2, r: float) -> Vector2:
	for o in obstacles:
		var op: Vector2 = o["p"]
		var rr: float = float(o["r"]) + r
		var d := p - op
		if d.length() < rr:
			p = op + (d.normalized() if d.length() > 0.001 else Vector2(1, 0)) * rr
	p.x = clampf(p.x, AREA.position.x + r, AREA.end.x - r)
	p.y = clampf(p.y, AREA.position.y + r, AREA.end.y - r)
	return p


# direzione verso il bersaglio, girando attorno agli ostacoli che ha davanti
func _steer(from: Vector2, to: Vector2) -> Vector2:
	var d := to - from
	if d.length() < 0.01:
		return Vector2.ZERO
	var dir := d.normalized()
	for o in obstacles:
		var op: Vector2 = o["p"]
		var rel := op - from
		var ahead := rel.dot(dir)
		if ahead <= 0.0 or ahead > d.length() + 0.5 or ahead > 4.0:
			continue
		var side := rel - dir * ahead
		var clear := float(o["r"]) + ZIA_R + 0.35
		if side.length() < clear:
			var perp := Vector2(-dir.y, dir.x)
			var s := -1.0 if side.dot(perp) > 0.0 else 1.0
			dir = (dir + perp * s * (1.0 - side.length() / clear) * 1.8).normalized()
	return dir


func _place(c: Node3D, p: Vector2, dir: Vector2) -> void:
	c.position = Vector3(p.x, 0, p.y)
	if dir.length() > 0.01:
		c.rotation.y = atan2(dir.x, dir.y)


func _turn(c: Node3D, dir: Vector2, delta: float, rate: float) -> void:
	if dir.length() < 0.01:
		return
	c.rotation.y = lerp_angle(c.rotation.y, atan2(dir.x, dir.y), 1.0 - exp(-delta * rate))


# ------------------------------------------------------------ loop

# cutscene d'ingresso (boss_cutscene.gd): dopo INIZIA la camera scende dal cielo sulla zia, lei alza la borsetta
func _start() -> void:
	if cine != null:
		return
	if cine_fatta:
		super._start()
		return
	hud.hide_overlay()
	Forme.sfx(self, "click.wav", -6.0)
	var c := BossCutscene.new()
	c.boss = zia
	c.from_cam = cam
	c.altezza = 1.7
	c.vicino = 1.1
	c.fronte = true
	c.quota = 2.0
	c.nascondi = [hud, bar.get_parent() if bar != null and bar.get_parent() is CanvasLayer else null]
	c.nome = "ZIA CARMELA"
	c.titolo = "La vipera. Borsetta carica."
	c.battuta = "«Il Rolex lo zio Gino l'aveva promesso a ME.»"
	c.colore = Color(0.62, 0.95, 0.35)
	c.suono = "zia_ride.wav"
	c.suono_db = 0.0
	c.suono_pitch = 0.8
	# braccia sempre sotto la spalla: col modello della zia, appena alza un braccio la manica nera si stira
	# (prima la borsetta alzata sopra la testa veniva tutta storta). Borsetta appesa alla destra lungo il fianco,
	# sinistra sul fianco, si sporge verso di te e ti urla in faccia.
	c.on_roar = func() -> void:
		zia.rag.r_hold = [Vector3(-0.22, 0.6, 0.04), Vector3(0.1, -1.0, 0.15), Vector3(1.0, 0.0, 0.0), "PRESA"]
		zia.rag.point_local = Vector3.ZERO
		zia.rag.set_mode("urla")
	c.on_done = _dopo_cutscene
	cine = c
	add_child(c)


func _dopo_cutscene() -> void:
	cine = null
	cine_fatta = true
	zia.rag.r_hold = []
	zia.rag.point_local = Vector3.ZERO
	zia.rag.set_mode("corsa")
	super._start()


func _on_start() -> void:
	zia_state = "fetch"
	_zia_say("L'EREDITA' E' MIA!", 2.0)
	Forme.sfx(self, "zia_ride.wav", -4.0)


func _level_key(k: int) -> void:
	if k == KEY_SHIFT or k == KEY_SPACE:
		_dash()
	elif k == KEY_E:
		if not me_item.is_empty():
			# lo posa davanti e per un attimo non lo riprende (prima cadeva a 0.8 m, dentro PICK_R: lo riprendeva subito)
			_drop_item(me_item, me_p + me_dir.normalized() * 1.0)
			me_mollato = me_item
			me_mollato_t = 1.2
			me_item = {}


func _dash() -> void:
	if dash_cd > 0.0 or me_stun > 0.0:
		return
	dash_t = DASH_T
	dash_cd = DASH_CD
	Forme.sfx(self, "fruscio.wav", -6.0, 1.3)


func _update_level(delta: float, diff: float) -> void:
	_update_phase(diff)
	_update_me(delta)
	_update_zia(delta)
	_update_items(delta)
	_update_bombs(delta)
	_update_spawns(delta, diff)
	_update_wish(delta)
	if my_score >= GOAL:
		_end(true)
	elif zia_score >= GOAL:
		_end(false)


func _update_phase(diff: float) -> void:
	var want := 1
	if diff > 0.25 or zia_score >= 50:
		want = 2
	if diff > 0.6 or zia_score >= 100:
		want = 3
	if want > phase:
		phase = want
		Forme.sfx(self, "zia_ride.wav", -2.0, 0.95)
		shake = 0.6
		if phase == 2:
			hud.notice("FASE 2: LA ZIA SI TOGLIE LE SCARPE\n(e tira le bomboniere del '87)")
			_zia_say("ADESSO BASTA!", 2.0)
		else:
			hud.notice("FASE 3: LA ZIA HA CHIAMATO L'AVVOCATO\n(corre come una ventenne)")
			_zia_say("TUTTO MIO!!", 2.0)
	bar.phase = phase


func _update_me(delta: float) -> void:
	me_stun = maxf(0.0, me_stun - delta)
	invuln = maxf(0.0, invuln - delta)
	dash_cd = maxf(0.0, dash_cd - delta)
	var dir := Vector2.ZERO
	if Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP):
		dir.y -= 1.0
	if Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN):
		dir.y += 1.0
	if Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT):
		dir.x -= 1.0
	if Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT):
		dir.x += 1.0
	if Pad.stick() != Vector2.ZERO:
		dir = Pad.stick()
	if has_meta("bot_move"):
		dir = get_meta("bot_move")
	if me_stun > 0.0:
		dir = Vector2.ZERO
	var spd := ME_SPEED * (0.8 * float(me_item["w"]) if not me_item.is_empty() else 1.0)
	var want := dir.normalized() * spd
	if dash_t > 0.0:
		dash_t -= delta
		want = me_dir.normalized() * DASH_V
		me_v = want
	else:
		me_v = me_v.move_toward(want, delta * 32.0)
	if dir.length() > 0.1 and dash_t <= 0.0:
		me_dir = dir.normalized()
	me_p = _collide(me_p + me_v * delta, ME_R)
	# non si passa attraverso la zia
	var dz := me_p - zia_p
	if dz.length() < ME_R + ZIA_R:
		me_p = zia_p + dz.normalized() * (ME_R + ZIA_R)
	_place(me, me_p, Vector2.ZERO)
	_turn(me, me_dir, delta, 14.0)
	me.speed = me_v.length() if dash_t <= 0.0 else 3.0
	if me_stun > 0.0:
		me.rag.set_mode("colpito")
	elif not me_item.is_empty():
		me.rag.set_mode("porta")
	else:
		me.rag.set_mode("corsa")
	var st := int(me.phase / PI)
	if st != step_me:
		step_me = st
		if me.speed > 0.5:
			Forme.sfx(self, "passo_%d.wav" % rng.randi_range(1, 3), -16.0, rng.randf_range(1.05, 1.2))
	# spintone: se la prende mentre porta qualcosa, lo molla
	if dash_t > 0.0 and zia_state != "stun" and me_p.distance_to(zia_p) < ME_R + ZIA_R + 0.25:
		_shove_zia()
	# raccoglie da solo quello che tocca (se ha le mani libere)
	if me_mollato_t > 0.0:
		me_mollato_t -= delta
		# finche' ci resti sopra non lo riprendi: si riprende solo dopo esserti allontanato
		if not me_mollato.is_empty() and me_p.distance_to(me_mollato["p"]) < PICK_R + 0.2:
			me_mollato_t = maxf(me_mollato_t, 0.05)
		if me_mollato_t <= 0.0:
			me_mollato = {}
	if me_item.is_empty() and me_stun <= 0.0:
		for it in items:
			if is_same(it, me_mollato):
				continue
			if it["state"] == "ground" and me_p.distance_to(it["p"]) < PICK_R:
				_take(it, true)
				break
	# consegna nel baule
	if not me_item.is_empty() and me_p.distance_to(MY_TRUNK) < DROP_R:
		_deliver(me_item, true)
		me_item = {}


func _shove_zia() -> void:
	dash_t = 0.0
	me_v = -me_v * 0.2
	shake = 0.9
	Forme.sfx(self, "borsettata.wav", -3.0, 1.25)
	Forme.sfx(self, "urto.wav", -6.0)
	var push := (zia_p - me_p).normalized()
	zia_v = push * 6.0
	if not zia_item.is_empty():
		_drop_item(zia_item, zia_p + push * 1.3)
		zia_item = {}
		hud.notice("SPINTONE!  La zia molla tutto")
	_zia_state("stun")
	_zia_say(ZIA_HURT[rng.randi() % ZIA_HURT.size()], 1.6)


func _hit_me(from: Vector2, what: String) -> void:
	if invuln > 0.0:
		return
	me_stun = 1.0
	invuln = 1.6
	shake = 1.0
	me_v = (me_p - from).normalized() * 5.0
	Forme.sfx(self, "borsettata.wav", -2.0)
	Forme.sfx(self, "ahia.wav", -6.0)
	if not me_item.is_empty():
		var it := me_item
		me_item = {}
		# se la zia ha le mani libere e ti e' addosso, se lo prende al volo
		if zia_item.is_empty() and zia_state != "stun" and zia_p.distance_to(me_p) < 2.0:
			_take(it, false)
			hud.notice(tr("%s!  La zia ti ha preso: %s") % [tr(what), tr(it["name"])])
		else:
			_drop_item(it, me_p + (me_p - from).normalized() * 1.0)
			hud.notice(tr("%s!  Ti e' caduto tutto") % tr(what))
	else:
		hud.notice(tr(what) + "!")


func _take(it: Dictionary, mine: bool) -> void:
	it["state"] = "me" if mine else "zia"
	(it["label"] as Label3D).visible = false
	(it["glow"] as MeshInstance3D).visible = false
	if mine:
		me_item = it
		Forme.sfx(self, "click.wav", -4.0, 0.8)
		if it["kind"] == "gatto":
			Forme.sfx(self, "miao.wav", -6.0, rng.randf_range(0.95, 1.1))
	else:
		zia_item = it
		_zia_say(ZIA_GRAB[rng.randi() % ZIA_GRAB.size()], 1.5)


func _drop_item(it: Dictionary, p: Vector2) -> void:
	it["state"] = "ground"
	it["p"] = _collide(p, 0.3)
	(it["label"] as Label3D).visible = true
	(it["glow"] as MeshInstance3D).visible = true
	var n: Node3D = it["node"]
	n.position = Vector3(it["p"].x, 0.0, it["p"].y)
	n.rotation = Vector3(0, rng.randf() * TAU, 0)
	Forme.sfx(self, "urto.wav", -12.0, 1.4)


func _deliver(it: Dictionary, mine: bool) -> void:
	var v: int = it["val"]
	if mine:
		if it["wanted"]:
			v *= 2
			hud.say("Mamma", "BRAVO! Era quello che volevo!", Color(0.6, 1.0, 0.6))
			ansia = maxf(0.0, ansia - 12.0)
			hud.set_ansia(ansia)
		my_score += v
		hud.notice("+%s   %s%s" % [_euro(v), tr(it["name"]), tr("  (x2 LA MAMMA)") if it["wanted"] else ""])
		Forme.sfx(self, "cassa.wav", -3.0)
	else:
		zia_score += v
		Forme.sfx(self, "cassa.wav", -8.0, 0.85)
		Forme.sfx(self, "zia_ride.wav", -6.0, rng.randf_range(0.95, 1.05))
		if it["wanted"]:
			hud.say("Mamma", "L'HA PRESO LA CARMELA?! Non ti parlo piu'.", Color(1, 0.6, 0.6))
			ansia += 12.0
			hud.set_ansia(ansia)
			if ansia >= 100.0:
				_finish(false, ansia_lose_text)
		else:
			hud.notice(tr("La zia incassa: %s (+%s)") % [tr(it["name"]), _euro(v)])
	if it["wanted"]:
		wish_kind = ""
	(it["node"] as Node3D).queue_free()
	(it["label"] as Node3D).queue_free()
	(it["glow"] as Node3D).queue_free()
	items.erase(it)
	bar.me = my_score
	bar.zia = zia_score


# ------------------------------------------------------------ la zia Carmela

func _zia_state(s: String) -> void:
	zia_state = s
	zia_t = 0.0
	swung = false
	thrown = false


func _zia_speed() -> float:
	var s := 4.55 + 0.5 * float(phase - 1)
	if my_score > zia_score + 20:
		s += 0.35                       # se stai vincendo di molto si arrabbia (e corre)
	if not zia_item.is_empty():
		s *= lerpf(float(zia_item["w"]), 1.0, 0.35)
	return s


func _update_zia(delta: float) -> void:
	zia_t += delta
	throw_cd -= delta
	var face := zia_dir
	var move := Vector2.ZERO
	var d_me := zia_p.distance_to(me_p)
	match zia_state:
		"fetch", "deliver", "chase":
			zia_think -= delta
			if zia_think <= 0.0:
				zia_think = 0.25
				_zia_decide(d_me)
			if zia_state == "deliver":
				move = _steer(zia_p, ZIA_TRUNK)
				if zia_p.distance_to(ZIA_TRUNK) < DROP_R - 0.2:
					_deliver(zia_item, false)
					zia_item = {}
					_zia_state("fetch")
			elif zia_state == "fetch":
				if zia_target.is_empty() or zia_target["state"] != "ground":
					zia_think = 0.0
				else:
					move = _steer(zia_p, zia_target["p"])
					if zia_p.distance_to(zia_target["p"]) < PICK_R:
						_take(zia_target, false)
						zia_target = {}
						_zia_state("deliver")
			else:
				move = _steer(zia_p, me_p + me_v * 0.3)
				if d_me < 1.6 and me_stun <= 0.0:
					_zia_state("swing")
					zia.rag.set_mode("lancia")
				elif phase >= 2 and throw_cd <= 0.0 and d_me > 3.5 and d_me < 11.0:
					_zia_state("throw")
					zia.rag.set_mode("lancia")
			# dalla fase 2 tira le bomboniere anche mentre va a prendere qualcosa
			if zia_state == "fetch" and phase >= 2 and throw_cd <= 0.0 and d_me > 3.5 and d_me < 9.0 and rng.randf() < delta * 1.5:
				_zia_state("throw")
				zia.rag.set_mode("lancia")
			if move.length() > 0.01:
				face = move
		"swing":
			face = me_p - zia_p
			if zia_t > 0.4 and not swung:
				swung = true
				Forme.sfx(self, "lancio.wav", -6.0, 0.8)
				var ang := absf(Vector2(sin(zia.rotation.y), cos(zia.rotation.y)).angle_to(me_p - zia_p))
				if d_me < 1.9 and ang < 1.35:
					_hit_me(zia_p, "BORSETTATA")
					_zia_say(ZIA_HIT[rng.randi() % ZIA_HIT.size()], 1.4)
			if zia_t > 0.95:
				_zia_state("chase")
		"throw":
			face = me_p - zia_p
			if zia_t > 0.5 and not thrown:
				thrown = true
				_throw_bomb()
			if zia_t > 0.9:
				throw_cd = rng.randf_range(2.2, 3.6) if phase == 2 else rng.randf_range(1.3, 2.4)
				_zia_state("chase" if zia_item.is_empty() else "deliver")
		"stun":
			if zia_t > 1.5:
				_zia_state("fetch")
		"idle", "end":
			pass
	var want := move * _zia_speed()
	zia_v = zia_v.move_toward(want, delta * (6.0 if zia_state == "stun" else 22.0))
	zia_p = _collide(zia_p + zia_v * delta, ZIA_R)
	var dz := zia_p - me_p
	if dz.length() < ME_R + ZIA_R:
		zia_p = me_p + dz.normalized() * (ME_R + ZIA_R)
	_place(zia, zia_p, Vector2.ZERO)
	_turn(zia, face, delta, 10.0)
	zia.speed = zia_v.length()
	if zia_state == "stun":
		zia.rag.set_mode("sconvolta")
	elif zia_state == "swing" or zia_state == "throw":
		pass
	elif not zia_item.is_empty():
		zia.rag.set_mode("porta")
	else:
		zia.rag.set_mode("corsa")
	zia.hand_slipper.visible = zia_item.is_empty()
	var st := int(zia.phase / PI)
	if st != step_zia:
		step_zia = st
		if zia.speed > 0.5:
			Forme.sfx(self, "passo_%d.wav" % rng.randi_range(1, 3), -20.0, rng.randf_range(1.35, 1.5))   # tacchetti


func _zia_decide(d_me: float) -> void:
	if not zia_item.is_empty():
		zia_state = "deliver"
		return
	# tu porti qualcosa e sei vicino: ti viene addosso
	var my_val: int = 0 if me_item.is_empty() else int(me_item["val"]) * (2 if me_item["wanted"] else 1)
	if my_val >= 6 and d_me < (8.0 + 1.5 * float(phase)) and me_stun <= 0.0 and invuln <= 0.0:
		zia_state = "chase"
		return
	var best: Dictionary = {}
	var best_s := -1.0
	for it in items:
		if it["state"] != "ground":
			continue
		var p: Vector2 = it["p"]
		var s := float(it["val"]) * (1.8 if it["wanted"] else 1.0) / (zia_p.distance_to(p) + 3.0)
		# lascia stare quello su cui stai arrivando tu
		if me_item.is_empty() and me_p.distance_to(p) < zia_p.distance_to(p) * 0.5:
			s *= 0.4
		if s > best_s:
			best_s = s
			best = it
	if best.is_empty():
		zia_state = "chase"
	else:
		zia_target = best
		zia_state = "fetch"


func _zia_say(txt: String, dur: float) -> void:
	balloon.text = txt
	balloon_t = dur


func _throw_bomb() -> void:
	var hand: Vector3 = zia.hand_slipper.global_position + Vector3(0, 0.3, 0)
	var lead := me_v * clampf(zia_p.distance_to(me_p) / BOMB_V, 0.2, 0.9) * 0.8
	var aim := me_p + lead + Vector2(rng.randf_range(-0.3, 0.3), rng.randf_range(-0.3, 0.3))
	var dh := aim - Vector2(hand.x, hand.z)
	var flight := maxf(0.35, dh.length() / BOMB_V)
	var v := Vector3(dh.x / flight, 0.0, dh.y / flight)
	v.y = (0.9 - hand.y) / flight + 0.5 * 9.8 * flight
	var n := Node3D.new()
	add_child(n)
	# bomboniera: sacchetto di tulle con i confetti e il nastro
	var tulle := Forme.mat("tulle", "", {"albedo_color": Color(0.98, 0.95, 0.96, 0.8), "transparency": BaseMaterial3D.TRANSPARENCY_ALPHA, "roughness": 0.6})
	var ribbon := Forme.mat("nastro_bomboniera", "", {"albedo_color": Color(0.95, 0.6, 0.75)})
	var cup := Forme.mat("vasetto_bomboniera", "", {"albedo_color": Color(0.95, 0.93, 0.9), "roughness": 0.1, "clearcoat_enabled": true})
	Forme.mi(n, Forme.cyl(0.11, 0.13, 0.16, 16), cup)
	Forme.mi(n, Forme.sphere(0.14, 12), tulle, Vector3(0, 0.12, 0))
	Forme.mi(n, Forme.cyl(0.05, 0.05, 0.03, 10), ribbon, Vector3(0, 0.2, 0))
	n.position = hand
	var sh := Forme.mi(self, Forme.cyl(0.22, 0.22, 0.004, 20), _shadow_mat(), Vector3(aim.x, 0.015, aim.y), Vector3.ZERO, Vector3.ONE, false)
	bombs.append({"node": n, "p": hand, "v": v, "shadow": sh})
	Forme.sfx(self, "lancio.wav", -6.0, rng.randf_range(1.0, 1.15))


func _update_bombs(delta: float) -> void:
	for b in bombs.duplicate():
		var v: Vector3 = b["v"]
		v.y -= 9.8 * delta
		var p: Vector3 = b["p"] + v * delta
		b["v"] = v
		b["p"] = p
		var n: Node3D = b["node"]
		n.position = p
		n.rotation.x += delta * 9.0
		var shd: MeshInstance3D = b["shadow"]
		shd.position = Vector3(p.x, 0.015, p.z)
		var flat := Vector2(p.x, p.z)
		var hit := flat.distance_to(me_p) < ME_R + 0.15 and p.y > 0.1 and p.y < 1.8
		if hit:
			_hit_me(Vector2(p.x - v.x, p.z - v.z), "BOMBONIERATA")
		if hit or p.y <= 0.05:
			Forme.sfx(self, "vetro.wav", -8.0 if hit else -12.0, rng.randf_range(0.9, 1.1))
			n.queue_free()
			shd.queue_free()
			bombs.erase(b)


# ------------------------------------------------------------ oggetti, lanci dalla finestra, desideri della mamma

func _update_items(delta: float) -> void:
	for it in items:
		var n: Node3D = it["node"]
		var lb: Label3D = it["label"]
		var glow: MeshInstance3D = it["glow"]
		match it["state"]:
			"air":
				var v: Vector3 = it["vel"]
				v.y -= 9.8 * delta
				var p: Vector3 = it["pos3"] + v * delta
				it["vel"] = v
				it["pos3"] = p
				n.position = p
				n.rotation.x += delta * 6.0
				glow.visible = false
				lb.visible = false
				if p.y <= 0.0:
					it["state"] = "ground"
					n.position = Vector3(it["p"].x, 0.0, it["p"].y)
					n.rotation = Vector3(0, rng.randf() * TAU, 0)
					(it["shadow"] as Node3D).queue_free()
					lb.visible = true
					glow.visible = true
					Forme.sfx(self, "urto.wav", -10.0, rng.randf_range(0.8, 1.1))
					if it["kind"] == "gatto":
						Forme.sfx(self, "miao.wav", -4.0, 1.2)
			"ground":
				# il gatto non sta fermo
				if it["kind"] == "gatto":
					it["wander_t"] = float(it["wander_t"]) - delta
					if float(it["wander_t"]) <= 0.0:
						it["wander_t"] = rng.randf_range(1.0, 2.5)
						it["wander"] = Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(0.0, 0.9)
					var w: Vector2 = it["wander"]
					it["p"] = _collide((it["p"] as Vector2) + w * delta, 0.3)
					if w.length() > 0.1:
						n.rotation.y = lerp_angle(n.rotation.y, atan2(w.x, w.y), 1.0 - exp(-delta * 6.0))
					n.position = Vector3(it["p"].x, 0.0, it["p"].y)
				var bob := 0.5 + 0.5 * sin(t * 4.0 + float(it["id"]))
				glow.position = Vector3(it["p"].x, 0.05, it["p"].y)
				glow.scale = Vector3(1.0 + 0.08 * bob, 0.05, 1.0 + 0.08 * bob)
				glow.material_override = _wish_mat() if it["wanted"] else it["glow_mat"]
				lb.position = Vector3(it["p"].x, 1.35 + 0.08 * bob, it["p"].y)
				lb.modulate = Color(1.0, 0.85, 0.3) if it["wanted"] else Color(1, 0.97, 0.88)
				lb.text = ("LA VUOLE LA MAMMA (x2)\n" if it["wanted"] else "") + "%s\n%s" % [it["name"], _euro(int(it["val"]))]
			"me", "zia":
				var who: Node3D = me if it["state"] == "me" else zia
				var fwd := Vector3(sin(who.rotation.y), 0, cos(who.rotation.y))
				n.position = who.position + fwd * 0.42 + Vector3(0, 0.82, 0)
				n.rotation.y = who.rotation.y
				n.scale = Vector3.ONE * 1.1


func _update_spawns(delta: float, diff: float) -> void:
	spawn_t -= delta
	if spawn_t > 0.0:
		return
	spawn_t = lerpf(4.2, 3.0, diff)
	var free := 0
	for it in items:
		if it["state"] == "ground" or it["state"] == "air":
			free += 1
	if free >= 4:
		return
	# il cugino Mirko butta la roba dalla finestra
	var wx: float = WINDOWS[rng.randi() % WINDOWS.size()]
	var from := Vector3(wx, 5.3 if rng.randf() < 0.5 else 1.9, -8.3)
	var it := _spawn_item(from, _free_spot(), rng.randf_range(0.9, 1.25))
	Forme.sfx(self, "fruscio.wav", -10.0, 0.8)
	if rng.randf() < 0.3:
		hud.say("Cugino Mirko", tr("Questo lo butto, tanto e' brutto: %s") % tr(it["name"]), Color(0.7, 0.85, 1.0))


func _update_wish(delta: float) -> void:
	wish_t -= delta
	if wish_t > 0.0:
		return
	wish_t = rng.randf_range(14.0, 18.0)
	var free := _free_items()
	var cands: Array = []
	for it in free:
		if not it["wanted"]:
			cands.append(it)
	if cands.is_empty():
		wish_t = 3.0
		return
	for it in items:
		it["wanted"] = false
	var w: Dictionary = cands[rng.randi() % cands.size()]
	w["wanted"] = true
	wish_kind = w["kind"]
	hud.say("Mamma", tr("PRENDI %s! Era della nonna!") % tr(str(w["name"])).to_upper(), Color(1.0, 0.85, 0.3))
	_say("arrabbiata", 3)


# ------------------------------------------------------------ fine

func _time_up() -> void:
	_end(my_score > zia_score)


func _end(win: bool) -> void:
	if state != S.PLAY:
		return
	_begin_ending()
	end_win = win
	end_t = 0.0
	zia_state = "end"
	me.speed = 0.0
	zia.speed = 0.0
	me_v = Vector2.ZERO
	zia_v = Vector2.ZERO
	for b in bombs:
		(b["node"] as Node3D).queue_free()
		(b["shadow"] as Node3D).queue_free()
	bombs.clear()
	if win:
		_zia_say("ERA MIO IL SERVIZIO BUONO...", 3.0)
		Forme.sfx(self, "trombone_triste.wav", -8.0)
	else:
		_zia_say("GRAZIE ZIO GINO!", 3.0)
		Forme.sfx(self, "zia_ride.wav", -2.0)


func _animate(delta: float) -> void:
	if state == S.ENDING:
		end_t += delta
		me.speed = 0.0
		zia.speed = 0.0
		_turn(zia, me_p - zia_p, delta, 4.0)
		_turn(me, zia_p - me_p, delta, 4.0)
		if end_win:
			zia.rag.set_mode("sconvolta" if end_t < 1.2 else "seduta_terra")
			zia.sit = clampf((end_t - 1.0) / 0.8, 0.0, 1.0)
			me.rag.set_mode("abbraccia")
		else:
			zia.rag.set_mode("abbraccia")
			me.rag.set_mode("sconvolta")
		if end_t > 3.0:
			var msg := tr(win_text) + tr("\n\nTu: %s   ·   Zia: %s") % [_euro(my_score), _euro(zia_score)]
			if not end_win:
				msg = tr("La zia Carmela si e' presa tutto.\nAnche il gatto. Anche la dentiera (se la mette).\n\nTu: %s   ·   Zia: %s") % [_euro(my_score), _euro(zia_score)]
			_finish(end_win, msg)
	# fumetto della zia
	balloon_t -= delta
	balloon.visible = balloon_t > 0.0
	balloon.position = zia.position + Vector3(0, 2.35 + 0.05 * sin(t * 8.0), 0)
	# zone dei bauli che pulsano (il tuo piu' forte se hai qualcosa in mano)
	var pulse := 0.5 + 0.5 * sin(t * 5.0)
	my_ring.scale = Vector3.ONE * (1.0 + (0.08 * pulse if not me_item.is_empty() else 0.0)) * Vector3(1, 0.05, 1)
	zia_ring.scale = Vector3(1, 0.05, 1)
	_update_camera(delta)


func _update_camera(delta: float, snap: bool = false) -> void:
	var p := Vector3(me_p.x, 0, me_p.y)
	var z := Vector3(zia_p.x, 0, zia_p.y)
	var want := p + ((z - p) * 0.3).limit_length(2.5)
	want.x = clampf(want.x, -8.0, 8.0)
	want.z = clampf(want.z, -5.0, 3.6)
	cam_focus = want if snap else cam_focus.lerp(want, 1.0 - exp(-delta * 4.0))
	shake = maxf(0.0, shake - delta * 2.5)
	var sh := Vector3(rng.randf_range(-1, 1), rng.randf_range(-1, 1), rng.randf_range(-1, 1)) * shake * 0.1
	var zoom := 0.7 if state == S.ENDING or state == S.OVER else 1.0
	cam.position = cam_focus + CAM_OFF * zoom + sh
	cam.look_at(cam_focus + Vector3(0, 0.6, 0) + sh * 0.5, Vector3.UP)


# ------------------------------------------------------------ barra del boss (in alto al centro)

class BossBar extends Control:
	var font: Font
	var me := 0
	var zia := 0
	var phase := 1
	var t := 0.0
	var goal := 150

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		position = Vector2(382, 14)
		size = Vector2(470, 112)

	func _process(delta: float) -> void:
		t += delta
		queue_redraw()

	func _draw() -> void:
		var box := StyleBoxFlat.new()
		box.bg_color = Color(0.06, 0.03, 0.06, 0.78)
		box.set_corner_radius_all(14)
		box.border_color = Color(0.75, 0.45, 1.0, 0.6)
		box.set_border_width_all(2)
		draw_style_box(box, Rect2(Vector2.ZERO, size))
		var title := tr("ZIA CARMELA, LA VIPERA")
		draw_string(font, Vector2(16, 26), title, HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color(0.95, 0.8, 1.0))
		# fasi: tre pallini
		for i in 3:
			var c := Vector2(size.x - 70 + i * 22, 20)
			var on := i < phase
			draw_circle(c, 7.0, Color(1.0, 0.3, 0.35) if on else Color(1, 1, 1, 0.15))
			if on and i == phase - 1:
				draw_arc(c, 9.5 + 1.5 * sin(t * 6.0), 0, TAU, 20, Color(1, 0.4, 0.4, 0.7), 2.0)
		draw_string(font, Vector2(size.x - 128, 26), tr("FASE"), HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(1, 1, 1, 0.6))
		_row(40, "TU", me, Color(1.0, 0.6, 0.22))
		_row(74, "ZIA", zia, Color(0.72, 0.38, 1.0))

	func _row(y: float, who: String, v: int, col: Color) -> void:
		var r := Rect2(60, y + 4, size.x - 190, 20)
		draw_string(font, Vector2(16, y + 20), tr(who), HORIZONTAL_ALIGNMENT_LEFT, -1, 16, col)
		draw_rect(r, Color(1, 1, 1, 0.08))
		var f := clampf(float(v) / float(goal), 0.0, 1.0)
		draw_rect(Rect2(r.position, Vector2(r.size.x * f, r.size.y)), col)
		draw_rect(Rect2(r.position, Vector2(r.size.x * f, 6)), Color(1, 1, 1, 0.25))
		for i in 4:
			var x := r.position.x + r.size.x * float(i + 1) / 5.0
			draw_line(Vector2(x, r.position.y), Vector2(x, r.end.y), Color(0, 0, 0, 0.35), 1.0)
		draw_rect(r, Color(1, 1, 1, 0.3), false, 1.0)
		var txt := ("€%d,000" if TranslationServer.get_locale().begins_with("en") else "%d.000 €") % v if v > 0 else "0 €"
		draw_string(font, Vector2(r.end.x + 10, y + 20), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color.WHITE)
