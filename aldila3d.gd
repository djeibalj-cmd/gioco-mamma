extends "res://livello_base.gd"
# LIVELLO 10: L'ALDILA' (prima persona, dietro lo sportello delle anime)
# Sei morto. Ti hanno messo allo Sportello Anime: smisti chi arriva.
# Sulla tabella c'e' il DECRETO DIVINO: chi ha uno di quei peccati va all'inferno, gli altri in paradiso.
# Il decreto cambia durante il turno. E la mamma chiama lo stesso.
#   A   PARADISO      D   INFERNO      I / O / P   rispondi alla mamma
# Sbagli o fai aspettare troppo: sale l'IRA DI DIO. Piena = game over.

const Ragazza := preload("res://ragazza.gd")
const GD := preload("res://giulia_dati.gd")
const Pub := preload("res://pub_asset.gd")

const SINS_START := [
	"Mette l'ananas sulla pizza",
	"Risponde a tutti nelle mail",
	"Manda vocali da 8 minuti",
	"Riunioni che potevano essere mail",
]
const SINS_DECREE1 := [
	"Non ha mai restituito un Tupperware",
	"Spoilera le serie TV",
]
const SINS_DECREE2 := [
	"Applaude quando atterra l'aereo",
]
const SINS_OTHER := [
	"Parcheggia in doppia fila 'un attimo'",
	"Ha detto 'ok boomer' alla nonna",
	"Mette like alla ex alle 3 di notte",
]
const GOOD := [
	"Chiamava la mamma ogni domenica",
	"Restituiva il carrello del supermercato",
	"Faceva la differenziata anche in vacanza",
	"Ha pagato le tasse (una volta)",
	"Lasciava 5 stelle al kebabbaro",
	"Ha donato il sangue (per il panino gratis)",
	"Ha guardato tutti i video di gatti",
	"Teneva i sacchetti dentro un sacchetto",
	"Diceva 'buongiorno' in ascensore",
]
const NAMES := ["Pasquale", "Assunta", "Ciro", "Graziella", "Brenda", "Kevin", "Gennaro", "Loredana", "Ivano", "Sharon", "Tiziano", "Rosaria", "Denis", "Ottavio"]
# anime speciali: ritornano personaggi dei livelli prima
const SPECIAL := [
	["Zio Gino", "Ha lasciato tutto al gatto", "Si pettinava il riporto da 40 anni"],
	["Mario (caduto dal cavo)", "Non aveva l'assicurazione", "Chiamava la mamma ogni domenica"],
	["Dott. Capone (il tuo capo)", "Riunioni che potevano essere mail", "Diceva 'siamo una famiglia'"],
	["L'esaminatore di guida", "Ha bocciato tua madre nell'89", "Ha bocciato anche te"],
	["Il gatto dello zio Gino", "Ha ereditato una casa", "Guardava tutti dall'alto"],
	["La zia Carmela", "Borsettate a un nipote", "Diceva 'lo zio voleva cosi''"],
]


class Pratica extends Control:
	# la scheda dell'anima (al centro, in basso) e il decreto divino (a sinistra)
	var name_s := ""
	var traits: Array = []
	var number := 1
	var sins: Array = []
	var decree_flash := 0.0
	var stamp := 0             # 0 niente, 1 paradiso, -1 inferno
	var stamp_t := 0.0
	var wait := 1.0            # 0..1 pazienza dell'anima
	var t := 0.0
	var show_card := false
	var font_b: Font
	var font_m: Font

	func _process(delta: float) -> void:
		t += delta
		stamp_t += delta
		decree_flash = maxf(0.0, decree_flash - delta * 0.6)
		queue_redraw()

	func _box(r: Rect2, bg: Color, border: Color, rad: int = 14) -> void:
		var sb := StyleBoxFlat.new()
		sb.bg_color = bg
		sb.set_corner_radius_all(rad)
		sb.border_color = border
		sb.set_border_width_all(3)
		sb.shadow_color = Color(0, 0, 0, 0.35)
		sb.shadow_size = 10
		draw_style_box(sb, r)

	func _draw() -> void:
		# --- decreto divino
		var dr := Rect2(Vector2(24, 196), Vector2(360, 54 + sins.size() * 40))
		_box(dr, Color(0.98, 0.94, 0.8, 0.95), Color(0.85, 0.65, 0.2).lerp(Color(1, 0.2, 0.1), decree_flash * absf(sin(t * 10.0))))
		draw_string(font_b, dr.position + Vector2(18, 34), tr("DECRETO DIVINO  ·  ALL'INFERNO:"), HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color(0.6, 0.12, 0.08))
		for i in sins.size():
			var y := dr.position.y + 70 + i * 40
			draw_circle(Vector2(dr.position.x + 26, y - 7), 5, Color(0.75, 0.15, 0.1))
			draw_string(font_m, Vector2(dr.position.x + 40, y), tr(str(sins[i])), HORIZONTAL_ALIGNMENT_LEFT, 310, 16, Color(0.2, 0.12, 0.08))
		if decree_flash > 0.0:
			draw_string(font_b, dr.position + Vector2(18, dr.size.y + 34), tr("NUOVO DECRETO!"), HORIZONTAL_ALIGNMENT_LEFT, -1, 26, Color(1, 0.85, 0.3).lerp(Color(1, 0.3, 0.2), absf(sin(t * 8.0))))
		if not show_card:
			return
		# --- la pratica dell'anima
		var r := Rect2(Vector2(410, 440), Vector2(450, 196))
		_box(r, Color(0.99, 0.97, 0.9), Color(0.75, 0.65, 0.45), 10)
		draw_string(font_m, r.position + Vector2(18, 28), tr("PRATICA N. %05d") % number, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(0.5, 0.42, 0.3))
		draw_string(font_m, r.position + Vector2(300, 28), tr("TIMBRARE IN DUPLICE COPIA"), HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(0.6, 0.5, 0.4))
		draw_string(font_b, r.position + Vector2(18, 62), tr(name_s), HORIZONTAL_ALIGNMENT_LEFT, 420, 26, Color(0.15, 0.1, 0.08))
		for i in traits.size():
			draw_string(font_m, r.position + Vector2(18, 98 + i * 30), "• " + tr(str(traits[i])), HORIZONTAL_ALIGNMENT_LEFT, 420, 18, Color(0.25, 0.2, 0.15))
		# barra della pazienza
		draw_rect(Rect2(r.position + Vector2(18, 160), Vector2(414, 6)), Color(0, 0, 0, 0.1))
		draw_rect(Rect2(r.position + Vector2(18, 160), Vector2(414 * wait, 6)), Color(0.3, 0.75, 0.4).lerp(Color(0.95, 0.3, 0.2), 1.0 - wait))
		draw_string(font_b, r.position + Vector2(18, 188), tr("[A]  PARADISO"), HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(0.75, 0.55, 0.1))
		draw_string(font_b, r.position + Vector2(300, 188), tr("[D]  INFERNO"), HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(0.75, 0.15, 0.1))
		# timbro
		if stamp != 0:
			var k := clampf(stamp_t / 0.12, 0.0, 1.0)
			var sc := lerpf(1.8, 1.0, k)
			var col := Color(0.85, 0.65, 0.1, 0.85) if stamp > 0 else Color(0.85, 0.12, 0.1, 0.85)
			var txt := tr("PARADISO") if stamp > 0 else tr("INFERNO")
			draw_set_transform(r.get_center() + Vector2(40, -10), -0.25, Vector2(sc, sc))
			var w := font_b.get_string_size(txt, 0, -1, 44).x
			draw_rect(Rect2(Vector2(-w / 2 - 16, -40), Vector2(w + 32, 62)), col, false, 5)
			draw_string(font_b, Vector2(-w / 2, 8), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 44, col)
			draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)


var cam: Camera3D
var ui: Pratica
var sins: Array = []
var souls: Array[Node3D] = []      # coda: la prima e' allo sportello
var cur: Dictionary = {}
var soul_t := 0.0
var soul_lim := 6.0
const INCIPIT := 1.0             # secondi per leggere il decreto prima della prima anima
var ira := 0.0
var sorted_n := 0
var number := 1
var decree := 0
var leaving: Array = []            # [nodo, direzione, tempo]
var stamp_arm: Node3D
var stamp_t := 0.0
var gate_l: OmniLight3D
var fire: OmniLight3D
var special_deck: Array = []
var display: Label3D


func _init() -> void:
	level_num = 11
	level_name = "L'ALDILA'"
	level_time = 70.0
	next_scene = "res://dentista3d.tscn"
	music_file = "musica_aldila.ogg"
	music_db = -12.0
	gap_min = 2.1
	gap_max = 3.4
	intro_text = "Sei morto. Ti hanno messo allo Sportello Anime: smisti chi arriva.\nAll'inferno chi ha un peccato del DECRETO DIVINO, gli altri in paradiso.\nIl decreto cambia. E la mamma chiama lo stesso.\n\nA    PARADISO          D    INFERNO\nI / O / P    rispondi alla mamma\n\nNon far arrabbiare Dio. Turno di 70 secondi."
	win_text = "Turno finito. Dio ti ha promosso Capo Sportello.\nLa mamma: \"Visto? Anche da morto hai trovato\nil posto fisso. Era ora.\""
	ansia_lose_text = "La mamma ha trovato il numero del Paradiso.\nHa parlato con Dio per tre ore.\nOra e' Dio che non risponde piu' alla mamma."
	mom_questions = [
		{"q": "Sei morto? E chi mi porta la spesa il sabato?", "a": ["Ho delegato il cugino", "Nessuno, mamma, sono morto", "Te la porto da quassù"], "good": 0},
		{"q": "Lassù fa freddo? Hai la maglia della salute?", "a": ["Sì mamma, anche da morto", "Sono un'anima, non ho la pelle", "Qui fa caldo, giù di sotto"], "good": 0},
		{"q": "Hai visto lo zio Gino? Digli che il gatto sta bene.", "a": ["Glielo dico, mamma", "Lo zio Gino l'ho mandato giù", "Il gatto ha venduto la casa"], "good": 0},
		{"q": "Mangi lassù? Ti vedo sciupato, anche per un morto.", "a": ["Manna tre volte al giorno", "I morti non mangiano, mamma", "Mangio solo nuvole"], "good": 0},
		{"q": "Almeno da morto l'hai trovato un posto fisso?", "a": ["Sì, a tempo indeterminato. Eterno.", "No, stage non retribuito", "Sono in prova per l'eternità"], "good": 0},
		{"q": "Il figlio della Gina è andato dritto in Paradiso. E tu?", "a": ["Ci lavoro, mamma, in Paradiso", "Sono in lista d'attesa", "Quello della Gina l'ho smistato io. Giù."], "good": 0},
		{"q": "Quando muoio pure io, mi tieni il posto vicino alla finestra?", "a": ["Certo mamma, prima fila", "Qui non ci sono finestre", "Mamma, non portarti sfiga"], "good": 0},
		{"q": "Dio ti tratta bene? Se no gli telefono io.", "a": ["Benissimo, non serve, mamma", "Chiamalo, ti prego", "Dio ha paura di te"], "good": 0},
		{"q": "Le mutande pulite per il Giudizio Universale le hai?", "a": ["Nuove, col cartellino", "Mi hanno seppellito senza", "Il Giudizio è oggi??"], "good": 0},
	]


# ------------------------------------------------------------ scena

func _build_level() -> void:
	make_env({"ambient_light_energy": 0.16, "tonemap_exposure": 0.55, "adjustment_contrast": 1.2, "adjustment_saturation": 1.08, "glow_intensity": 0.45, "glow_bloom": 0.02, "glow_hdr_threshold": 1.6,
		"fog_enabled": true, "fog_light_color": Color(0.95, 0.86, 0.74), "fog_density": 0.0012, "fog_sky_affect": 0.2}, {
		"sky_top_color": Color(0.85, 0.88, 1.0), "sky_horizon_color": Color(1.0, 0.92, 0.78),
		"ground_bottom_color": Color(0.6, 0.55, 0.5), "ground_horizon_color": Color(0.95, 0.85, 0.72), "sky_energy_multiplier": 0.6})
	var sun := DirectionalLight3D.new()
	sun.transform.basis = Basis.looking_at(Vector3(0.2, -0.6, 0.7).normalized(), Vector3.UP)
	Forme.put(sun, {"light_color": Color(1.0, 0.9, 0.7), "light_energy": 1.45, "shadow_enabled": true, "shadow_blur": 1.5, "light_angular_distance": 0.8,
		"light_volumetric_fog_energy": 0.0})
	add_child(sun)
	_build_clouds()
	_build_counter()
	_build_gates()
	cam = make_camera(60.0, 200.0)
	cam.position = Vector3(0, 1.45, 0.9)
	cam.rotation_degrees = Vector3(-7.0, 0, 0)
	cam.rotation_degrees = Vector3(-6, 0, 0)
	add_child(cam)
	if QUALITY >= 1:
		var attr := CameraAttributesPractical.new()
		Forme.put(attr, {"dof_blur_far_enabled": true, "dof_blur_far_distance": 12.0, "dof_blur_far_transition": 15.0, "dof_blur_amount": 0.06})
		cam.attributes = attr
	for i in 7:
		souls.append(_ghost(i))
	_place_queue(1.0)


func _build_clouds() -> void:
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode cull_disabled, depth_draw_opaque;
uniform sampler2D n1 : repeat_enable, filter_linear_mipmap;
void fragment() {
	vec2 uv = UV * 14.0;
	float a = texture(n1, uv + TIME * vec2(0.004, 0.002)).r;
	float b = texture(n1, uv * 2.3 - TIME * vec2(0.003, 0.001)).r;
	float d = a * 0.7 + b * 0.3;
	ALBEDO = mix(vec3(0.62, 0.62, 0.74), vec3(0.92, 0.9, 0.88), smoothstep(0.3, 0.75, d));
	ROUGHNESS = 1.0;
	NORMAL_MAP = vec3(0.5 + (a - b) * 0.6, 0.5 + (b - 0.5) * 0.6, 1.0);
}
void vertex() {
	vec2 uv = UV * 14.0;
	VERTEX.y += (texture(n1, uv).r - 0.5) * 0.9;
}
"""
	var mat := ShaderMaterial.new()
	mat.shader = sh
	var nt := NoiseTexture2D.new()
	var fn := FastNoiseLite.new()
	fn.seed = 9
	fn.frequency = 0.012
	fn.fractal_octaves = 5
	nt.noise = fn
	nt.seamless = true
	nt.width = 512
	nt.height = 512
	nt.generate_mipmaps = true
	mat.set_shader_parameter("n1", nt)
	var pm := PlaneMesh.new()
	pm.size = Vector2(160, 160)
	pm.subdivide_width = 160
	pm.subdivide_depth = 160
	var mi := MeshInstance3D.new()
	mi.mesh = pm
	mi.material_override = mat
	mi.position = Vector3(0, -0.2, -40)
	add_child(mi)
	# nuvoloni lontani
	var puff := Forme.mat("nuvola", "", {"albedo_color": Color(0.86, 0.84, 0.82), "roughness": 1.0, "rim_enabled": true, "rim": 0.6, "rim_tint": 0.4})
	var r := RandomNumberGenerator.new()
	r.seed = 4
	for k in 26:
		var p := Vector3(r.randf_range(-40, 40), r.randf_range(-1, 3), r.randf_range(-60, -18))
		for j in 4:
			Forme.mi(self, Forme.sphere(1.0, 16), puff, p + Vector3(r.randf_range(-3, 3), r.randf_range(0, 1.5), r.randf_range(-1, 1)),
				Vector3.ZERO, Vector3.ONE * r.randf_range(1.5, 3.5), false)


func _build_counter() -> void:
	var marble: Material = Forme.mat("marmo", "marmo", {"albedo_color": Color(0.66, 0.64, 0.62), "uv1_triplanar": true, "uv1_scale": Vector3(0.6, 0.6, 0.6), "roughness": 0.15, "clearcoat_enabled": true})
	var marble_d: Material = Forme.mat("marmo_scuro_sportello", "marmo", {"albedo_color": Color(0.45, 0.5, 0.6), "uv1_triplanar": true, "uv1_scale": Vector3(0.8, 0.8, 0.8), "roughness": 0.1, "clearcoat_enabled": true})
	# marmi veri (ambientCG, CC0, vedi CREDITI_ASSET.md): se mancano restano quelli di prima
	var mv := Pub.mat_acg("Marble021", {"albedo_color": Color(0.78, 0.76, 0.74), "uv1_triplanar": true, "uv1_scale": Vector3(0.6, 0.6, 0.6), "roughness": 0.15, "roughness_texture": null, "clearcoat_enabled": true}, Pub.CC0)
	if mv != null:
		marble = mv
	var md := Pub.mat_acg("Marble012", {"albedo_color": Color(0.6, 0.66, 0.8), "uv1_triplanar": true, "uv1_scale": Vector3(0.8, 0.8, 0.8), "roughness": 0.1, "roughness_texture": null, "clearcoat_enabled": true}, Pub.CC0)
	if md != null:
		marble_d = md
	var gold := Forme.mat("oro_chiesa", "", {"albedo_color": Color(0.95, 0.72, 0.32), "metallic": 1.0, "roughness": 0.3})
	var glass := Forme.mat("vetro_sportello", "", {"albedo_color": Color(0.9, 0.95, 1.0, 0.1), "transparency": BaseMaterial3D.TRANSPARENCY_ALPHA, "roughness": 0.03, "metallic": 0.3})
	var paper := Forme.mat("carta", "", {"albedo_color": Color(0.98, 0.96, 0.9), "roughness": 0.9})
	# bancone di marmo con i pannelli, lo zoccolo scuro e i bordi dorati
	Forme.mi(self, Forme.rbox(3.6, 0.9, 0.7, 0.03), marble, Vector3(0, 0.5, 0))
	Forme.mi(self, Forme.rbox(3.64, 0.12, 0.74, 0.03), marble_d, Vector3(0, 0.06, 0))
	Forme.mi(self, Forme.rbox(3.76, 0.07, 0.84, 0.03), marble, Vector3(0, 1.0, 0.02))
	Forme.mi(self, Forme.rbox(3.78, 0.02, 0.02, 0.008), gold, Vector3(0, 1.0, 0.44))
	for k in 4:
		var px := -1.35 + float(k) * 0.9
		Forme.mi(self, Forme.rbox(0.7, 0.55, 0.02, 0.01), marble_d, Vector3(px, 0.52, -0.355))
		Forme.mi(self, Forme.rbox(0.74, 0.59, 0.01, 0.005), gold, Vector3(px, 0.52, -0.348))
	# vetro con la cornice dorata e il foro per parlare
	Forme.mi(self, Forme.box(3.6, 1.2, 0.02), glass, Vector3(0, 1.65, -0.32), Vector3.ZERO, Vector3.ONE, false)
	var hole := TorusMesh.new()
	hole.inner_radius = 0.09
	hole.outer_radius = 0.11
	Forme.mi(self, hole, gold, Vector3(0, 1.22, -0.31), Vector3(90, 0, 0), Vector3(1, 0.4, 1), false)
	var col := Forme.pts([[0.0, 0.0], [0.09, 0.0], [0.09, 0.04], [0.06, 0.08], [0.05, 1.12], [0.07, 1.18], [0.09, 1.25], [0.0, 1.25]])
	for sx in [-1.8, 1.8]:
		Forme.mi(self, Forme.lathe("colonnina_sportello", col, 20, 0.0, 0.006, 10), gold, Vector3(sx, 1.03, -0.32))
	Forme.mi(self, Forme.rbox(3.8, 0.1, 0.14, 0.03), gold, Vector3(0, 2.3, -0.32))
	# cartello dello sportello con la cornice
	var sign_m := Forme.mat("cartello_sportello", "", {"albedo_color": Color(0.1, 0.2, 0.45), "roughness": 0.3, "clearcoat_enabled": true})
	Forme.mi(self, Forme.rbox(2.5, 0.5, 0.04, 0.02), gold, Vector3(0, 2.7, -0.33))
	Forme.mi(self, Forme.rbox(2.4, 0.42, 0.04, 0.015), sign_m, Vector3(0, 2.7, -0.31))
	for sx in [-1.0, 1.0]:
		Forme.mi(self, Forme.tube("", [Vector3(sx * 1.1, 2.95, -0.32), Vector3(sx * 1.1, 3.6, -0.32)], 0.008, 4), gold)
	var l := Label3D.new()
	Forme.put(l, {"text": "SPORTELLO ANIME  ·  ORARIO 12:00 - 12:15", "font_size": 40, "pixel_size": 0.0035, "modulate": Color(1, 0.95, 0.8), "outline_size": 0, "shaded": false})
	l.position = Vector3(0, 2.72, -0.285)
	add_child(l)
	var l2 := Label3D.new()
	Forme.put(l2, {"text": "CHIUSO PER PAUSA PRANZO ETERNA\nIL MARTEDI' E IL GIOVEDI'", "font_size": 26, "pixel_size": 0.003, "modulate": Color(0.85, 0.2, 0.15), "outline_size": 0, "shaded": true})
	l2.position = Vector3(1.25, 1.35, -0.3)
	l2.rotation_degrees = Vector3(0, 0, 4)
	add_child(l2)
	Forme.mi(self, Forme.box(0.95, 0.3, 0.004), paper, Vector3(1.25, 1.35, -0.307), Vector3(0, 0, 4))
	Forme.mi(self, Forme.box(0.12, 0.04, 0.003), Forme.mat("scotch", "", {"albedo_color": Color(1, 1, 0.9, 0.5), "transparency": BaseMaterial3D.TRANSPARENCY_ALPHA}), Vector3(0.8, 1.49, -0.304), Vector3(0, 0, 30))
	# display del numero servito
	var disp := Forme.mat("display_nero", "", {"albedo_color": Color(0.02, 0.02, 0.02), "roughness": 0.2})
	Forme.mi(self, Forme.rbox(0.95, 0.4, 0.08, 0.03), Forme.mat("plastica_display", "plastica_auto", {"albedo_color": Color(0.85, 0.85, 0.87)}), Vector3(-1.2, 2.7, -0.33))
	Forme.mi(self, Forme.rbox(0.85, 0.3, 0.02, 0.01), disp, Vector3(-1.2, 2.7, -0.285))
	display = Label3D.new()
	Forme.put(display, {"text": "00001", "font_size": 64, "pixel_size": 0.0035, "modulate": Color(1, 0.3, 0.2), "outline_size": 0, "shaded": false})
	display.position = Vector3(-1.2, 2.7, -0.27)
	add_child(display)
	var l3 := Label3D.new()
	Forme.put(l3, {"text": "ATTESA STIMATA: ETERNITA'", "font_size": 20, "pixel_size": 0.003, "modulate": Color(0.3, 0.3, 0.35), "outline_size": 0})
	l3.position = Vector3(-1.2, 2.42, -0.3)
	add_child(l3)
	# sul bancone: pila di pratiche, tazza, campanello, lampada da sportello, portapenne
	for k in 8:
		Forme.mi(self, Forme.rbox(0.24, 0.006, 0.32, 0.002), paper, Vector3(-1.1, 1.04 + float(k) * 0.007, 0.15), Vector3(0, float(k) * 3.0, 0))
	Forme.mi(self, Forme.rbox(0.05, 0.03, 0.34, 0.01), Forme.mat("graffetta_rossa", "", {"albedo_color": Color(0.8, 0.1, 0.1)}), Vector3(-1.0, 1.1, 0.15))
	var mug := Forme.mat("tazza", "", {"albedo_color": Color(0.95, 0.95, 0.93), "roughness": 0.2, "clearcoat_enabled": true})
	var prof := Forme.pts([[0.0, 0.0], [0.036, 0.0], [0.04, 0.004], [0.042, 0.02], [0.043, 0.1], [0.039, 0.1], [0.038, 0.012], [0.0, 0.012]])
	Forme.mi(self, Forme.lathe("tazza_call", prof, 40), mug, Vector3(1.05, 1.035, 0.2))
	Forme.mi(self, Forme.tube("manico_tazza_aldila", [Vector3(1.09, 1.115, 0.2), Vector3(1.115, 1.11, 0.2), Vector3(1.125, 1.085, 0.2), Vector3(1.115, 1.06, 0.2), Vector3(1.09, 1.055, 0.2)], 0.006, 8), mug)
	var ml := Label3D.new()
	Forme.put(ml, {"text": "IL MIGLIOR\nDIPENDENTE\nDELL'ETERNITA'", "font_size": 20, "pixel_size": 0.0008, "modulate": Color(0.7, 0.5, 0.1), "outline_size": 0, "shaded": true})
	ml.position = Vector3(1.05, 1.09, 0.244)
	add_child(ml)
	var bell := Forme.pts([[0.0, 0.0], [0.06, 0.0], [0.06, 0.01], [0.055, 0.03], [0.04, 0.055], [0.02, 0.065], [0.008, 0.07], [0.008, 0.085], [0.0, 0.09]])
	Forme.mi(self, Forme.lathe("campanello", bell, 24), gold, Vector3(-0.62, 1.035, 0.02))
	var stamps := Forme.mat("tampone", "", {"albedo_color": Color(0.15, 0.15, 0.2), "roughness": 0.6})
	Forme.mi(self, Forme.rbox(0.18, 0.03, 0.12, 0.01), stamps, Vector3(0.25, 1.05, 0.28))
	Forme.mi(self, Forme.rbox(0.16, 0.005, 0.1, 0.008), Forme.mat("inchiostro", "", {"albedo_color": Color(0.5, 0.05, 0.05), "roughness": 0.2}), Vector3(0.25, 1.066, 0.28))
	var penp := Forme.pts([[0.0, 0.0], [0.04, 0.0], [0.04, 0.11], [0.035, 0.11], [0.035, 0.005], [0.0, 0.005]])
	Forme.mi(self, Forme.lathe("portapenne", penp, 20), gold, Vector3(1.45, 1.035, 0.12))
	for k in 3:
		Forme.mi(self, Forme.cyl(0.004, 0.004, 0.16, 6), Forme.mat("piuma", "", {"albedo_color": Color(1, 1, 1), "roughness": 0.9}), Vector3(1.45 + float(k - 1) * 0.012, 1.15, 0.12), Vector3(float(k - 1) * 12.0, 0, float(k - 1) * 10.0))
	# il braccio col timbro
	stamp_arm = Node3D.new()
	stamp_arm.position = Vector3(0.5, 1.2, 0.25)
	add_child(stamp_arm)
	var wood := Forme.mat("manico_timbro", "legno", {"albedo_color": Color(0.6, 0.4, 0.25), "roughness": 0.35, "clearcoat_enabled": true})
	var rub := Forme.mat("gomma_timbro", "", {"albedo_color": Color(0.7, 0.1, 0.1)})
	var skin := Forme.mat("pelle_fantasma", "", {"albedo_color": Color(0.9, 0.92, 1.0), "emission_enabled": true, "emission": Color(0.7, 0.75, 1.0), "emission_energy_multiplier": 0.25, "roughness": 0.5})
	var hp := Forme.pts([[0.0, 0.0], [0.05, 0.0], [0.05, 0.02], [0.02, 0.04], [0.016, 0.09], [0.035, 0.12], [0.04, 0.15], [0.02, 0.18], [0.0, 0.185]])
	Forme.mi(stamp_arm, Forme.lathe("manico_timbro", hp, 20), wood, Vector3(0, 0.015, 0))
	Forme.mi(stamp_arm, Forme.rbox(0.1, 0.025, 0.07, 0.006), rub, Vector3(0, 0.0, 0))
	var hand := MeshInstance3D.new()
	hand.mesh = Ragazza._mesh(GD.MANO_PRESA, false)
	hand.material_override = skin
	var hb := Node3D.new()
	hb.add_child(hand)
	hb.transform = Transform3D(Basis(Vector3(0, 0, -1), Vector3(-1, 0, 0), Vector3(0, 1, 0)).rotated(Vector3.UP, 0.3), Vector3(0, 0.11, 0) - Ragazza.GRIP.rotated(Vector3.UP, 0.3))
	stamp_arm.add_child(hb)
	Forme.mi(stamp_arm, Forme.capsule(0.05, 0.5), Forme.mat("tunica", "lino", {"albedo_color": Color(0.97, 0.96, 0.93)}), Vector3(0.12, 0.12, 0.25), Vector3(-70, 0, -15))


func _build_gates() -> void:
	var gold := Forme.mat("oro_chiesa", "", {})
	var marble := Forme.mat("marmo", "marmo", {})
	# paradiso: cancello dorato a sinistra, in alto, su una nuvola, con le colonne e i ricci
	var g := Node3D.new()
	g.position = Vector3(-6.5, 2.0, -9)
	g.rotation_degrees = Vector3(0, 30, 0)
	add_child(g)
	var bar := Forme.pts([[0.0, 0.0], [0.05, 0.0], [0.035, 0.08], [0.03, 2.9], [0.05, 2.95], [0.03, 3.0], [0.06, 3.1], [0.0, 3.25]])
	for k in 9:
		var hgt := 1.0 + 0.25 * cos((float(k) - 4.0) / 4.0 * PI * 0.5)
		Forme.mi(g, Forme.lathe("sbarra_paradiso", bar, 10), gold, Vector3(-1.2 + float(k) * 0.3, 0, 0), Vector3.ZERO, Vector3(1, hgt, 1))
	for y in [0.4, 2.2]:
		Forme.mi(g, Forme.rbox(2.6, 0.06, 0.06, 0.02), gold, Vector3(0, y, 0))
	# ricci tra le sbarre
	for k in 8:
		var cx := -1.05 + float(k) * 0.3
		var pts := []
		for i in 13:
			var a := float(i) / 12.0 * TAU * 0.9
			var rr := 0.12 * (1.0 - float(i) / 16.0)
			pts.append(Vector3(cos(a) * rr * (1.0 if k % 2 == 0 else -1.0), 1.3 + sin(a) * rr, 0))
		Forme.mi(g, Forme.tube("ricciolo_%d" % (k % 2), pts, 0.012, 5), gold, Vector3(cx, 0, 0))
	var pil := Forme.pts([[0.0, 0.0], [0.32, 0.0], [0.32, 0.18], [0.26, 0.26], [0.22, 3.4], [0.3, 3.5], [0.34, 3.65], [0.0, 3.65]])
	for sx in [-1.55, 1.55]:
		Forme.mi(g, Forme.lathe("pilastro_paradiso", pil, 24, 0.0, 0.02, 12), marble, Vector3(sx, -0.1, 0))
		Forme.mi(g, Forme.sphere(0.22, 16), gold, Vector3(sx, 3.8, 0))
	var arch := TorusMesh.new()
	arch.inner_radius = 1.25
	arch.outer_radius = 1.4
	arch.rings = 48
	Forme.mi(g, arch, gold, Vector3(0, 3.3, 0), Vector3(90, 0, 0), Vector3(1, 1, 0.8))
	var lp := Label3D.new()
	Forme.put(lp, {"text": "PARADISO", "font_size": 64, "pixel_size": 0.008, "modulate": Color(1, 0.85, 0.35), "outline_size": 10, "outline_modulate": Color(0.5, 0.3, 0.05)})
	lp.position = Vector3(0, 4.5, 0)
	g.add_child(lp)
	var puff := Forme.mat("nuvola", "", {})
	var r := RandomNumberGenerator.new()
	r.seed = 12
	for k in 9:
		Forme.mi(g, Forme.sphere(1.0, 16), puff, Vector3(r.randf_range(-2.4, 2.4), r.randf_range(-0.6, -0.2), r.randf_range(-0.6, 0.8)), Vector3.ZERO, Vector3.ONE * r.randf_range(0.6, 1.1), false)
	# raggi di luce dietro il cancello
	var ray := Forme.mat("raggio_paradiso", "", {"albedo_color": Color(1, 0.92, 0.6, 0.08), "transparency": BaseMaterial3D.TRANSPARENCY_ALPHA, "shading_mode": BaseMaterial3D.SHADING_MODE_UNSHADED, "cull_mode": BaseMaterial3D.CULL_DISABLED, "blend_mode": BaseMaterial3D.BLEND_MODE_ADD, "disable_fog": true})
	for k in 7:
		Forme.mi(g, Forme.quad(0.5, 9.0), ray, Vector3(0, 2.0, -0.6), Vector3(0, 0, -45.0 + float(k) * 15.0), Vector3.ONE, false)
	gate_l = OmniLight3D.new()
	gate_l.position = Vector3(0, 2.0, 0.5)
	Forme.put(gate_l, {"light_color": Color(1.0, 0.85, 0.5), "light_energy": 3.0, "omni_range": 8.0, "shadow_enabled": false})
	g.add_child(gate_l)
	# inferno: portale di roccia con le pietre e il magma, a destra
	var h := Node3D.new()
	h.position = Vector3(6.0, 0.0, -8)
	h.rotation_degrees = Vector3(0, -30, 0)
	add_child(h)
	var stone := Forme.mat("pietra_inferno", "roccia", {"albedo_color": Color(0.8, 0.45, 0.36), "uv1_triplanar": true, "uv1_scale": Vector3(0.8, 0.8, 0.8)})
	for k in 7:
		var y := 0.28 + float(k) * 0.5
		for sx in [-1.0, 1.0]:
			Forme.mi(h, Forme.rbox(0.6 + float(k % 2) * 0.12, 0.48, 0.62, 0.08), stone, Vector3(sx * (1.42 + float((k + int(sx)) % 3) * 0.04), y, 0), Vector3(0, float(k) * 7.0, sx * 2.0))
	for k in 7:
		var a := PI * float(k) / 6.0
		Forme.mi(h, Forme.rbox(0.55, 0.5, 0.64, 0.08), stone, Vector3(cos(a) * 1.42, 3.55 + sin(a) * 0.7, 0), Vector3(0, 0, rad_to_deg(a) - 90.0))
	# corna sopra il portale
	for sx in [-1.0, 1.0]:
		Forme.mi(h, Forme.tube("corno_inferno_%d" % int(sx), [Vector3(sx * 0.9, 4.1, 0), Vector3(sx * 1.4, 4.6, 0.1), Vector3(sx * 1.5, 5.2, 0.2), Vector3(sx * 1.3, 5.5, 0.25)], 0.11, 10), Forme.mat("osso", "", {"albedo_color": Color(0.9, 0.85, 0.72), "roughness": 0.5}))
	var lava_sh := Shader.new()
	lava_sh.code = """
shader_type spatial;
render_mode unshaded;
void fragment() {
	vec2 uv = UV * vec2(3.0, 4.0);
	float n = sin(uv.x * 5.0 + TIME * 1.3) * sin(uv.y * 4.0 - TIME * 2.1) + sin((uv.x + uv.y) * 7.0 + TIME * 0.7) * 0.5;
	float v = smoothstep(-0.4, 1.2, n) * (1.2 - UV.y * 0.6);
	ALBEDO = mix(vec3(0.35, 0.03, 0.0), vec3(1.0, 0.75, 0.2), v) * 2.4;
}
"""
	var lava := ShaderMaterial.new()
	lava.shader = lava_sh
	var lq := QuadMesh.new()
	lq.size = Vector2(2.3, 3.6)
	Forme.mi(h, lq, lava, Vector3(0, 1.85, -0.12), Vector3.ZERO, Vector3.ONE, false)
	var lh := Label3D.new()
	Forme.put(lh, {"text": "INFERNO\n(WI-FI GRATIS MA NON FUNZIONA)", "font_size": 48, "pixel_size": 0.007, "modulate": Color(1, 0.35, 0.2), "outline_size": 10, "outline_modulate": Color(0.2, 0.02, 0.0)})
	lh.position = Vector3(0, 5.8, 0)
	h.add_child(lh)
	fire = OmniLight3D.new()
	fire.position = Vector3(0, 1.6, 0.8)
	Forme.put(fire, {"light_color": Color(1.0, 0.35, 0.1), "light_energy": 3.0, "omni_range": 8.0, "shadow_enabled": false})
	h.add_child(fire)
	# la coda: colonnine dorate con il cordone di velluto
	var vel := Forme.mat("cordone_velluto", "velluto", {"albedo_color": Color(0.7, 0.1, 0.15), "uv1_triplanar": true})
	var post := Forme.pts([[0.0, 0.0], [0.16, 0.0], [0.16, 0.03], [0.04, 0.06], [0.03, 0.9], [0.05, 0.95], [0.04, 1.0], [0.0, 1.02]])
	var prev := Vector3.ZERO
	for k in 6:
		for sx in [-0.75, 0.75]:
			var pp := Vector3(sx + sin(float(k) * 0.9) * 0.3, 0.0, -1.6 - float(k) * 1.3)
			Forme.mi(self, Forme.lathe("colonnina_coda", post, 16), gold, pp)
			if k > 0:
				prev = Vector3(sx + sin(float(k - 1) * 0.9) * 0.3, 0.0, -1.6 - float(k - 1) * 1.3)
				var mid := (prev + pp) * 0.5 + Vector3(0, 0.78, 0)
				Forme.mi(self, Forme.tube("", [prev + Vector3(0, 0.95, 0), mid, pp + Vector3(0, 0.95, 0)], 0.022, 6), vel)


func _ghost(i: int) -> Node3D:
	var n := Node3D.new()
	add_child(n)
	var body := Forme.mat("anima", "", {"albedo_color": Color(0.92, 0.94, 1.0, 0.75), "transparency": BaseMaterial3D.TRANSPARENCY_ALPHA,
		"emission_enabled": true, "emission": Color(0.75, 0.82, 1.0), "emission_energy_multiplier": 0.22, "rim_enabled": true, "rim": 0.8, "roughness": 0.45})
	var gold := Forme.mat("aureola", "", {"albedo_color": Color(1, 0.85, 0.3), "emission_enabled": true, "emission": Color(1, 0.8, 0.3), "emission_energy_multiplier": 2.0})
	var eye := Forme.mat("occhi_anima", "", {"albedo_color": Color(0.05, 0.05, 0.1)})
	var prof := Forme.pts([[0.0, 1.62], [0.13, 1.6], [0.19, 1.5], [0.2, 1.38], [0.16, 1.28], [0.24, 1.2], [0.3, 0.9], [0.34, 0.4], [0.4, 0.05], [0.0, 0.05]])
	Forme.mi(n, Forme.lathe("fantasma", prof, 28, 0.0, 0.03, 7), body)
	for sx in [-1.0, 1.0]:
		Forme.mi(n, Forme.sphere(1.0, 10), eye, Vector3(sx * 0.07, 1.46, 0.175), Vector3.ZERO, Vector3(0.028, 0.045, 0.02))
		Forme.mi(n, Forme.capsule(0.06, 0.45), body, Vector3(sx * 0.3, 1.0, 0.05), Vector3(0, 0, sx * 20.0))
	Forme.mi(n, Forme.sphere(1.0, 10), eye, Vector3(0, 1.36, 0.18), Vector3.ZERO, Vector3(0.04, 0.025, 0.02))
	var halo := TorusMesh.new()
	halo.inner_radius = 0.12
	halo.outer_radius = 0.15
	Forme.mi(n, halo, gold, Vector3(0, 1.8, 0), Vector3.ZERO, Vector3.ONE, false)
	n.set_meta("seed", float(i) * 1.7)
	return n


func _place_queue(k: float) -> void:
	for i in souls.size():
		var target := Vector3(0, 0.15, -1.1) if i == 0 else Vector3(sin(float(i) * 0.9) * 0.4, 0.15, -2.2 - float(i - 1) * 1.3)
		souls[i].position = souls[i].position.lerp(target, k)
		souls[i].rotation.y = 0.0


# ------------------------------------------------------------ smistamento

func _after_hud() -> void:
	hud.show_meter("IRA DI DIO", Color(1.0, 0.75, 0.2))
	hud.set_meter(0.0)
	var lay := CanvasLayer.new()
	lay.layer = 4
	add_child(lay)
	ui = Pratica.new()
	ui.size = Vector2(1280, 720)
	ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.font_b = load("res://assets/font/Poppins-Bold.ttf")
	ui.font_m = load("res://assets/font/Poppins-Medium.ttf")
	lay.add_child(ui)
	sins = SINS_START.duplicate()
	ui.sins = sins
	var amb := Forme.player(self, "coro.ogg", -18.0, true)
	amb.play()


func _on_start() -> void:
	# 1 secondo di incipit: prima della prima anima si legge il decreto (chi va all'inferno)
	hud.notice("Leggi il decreto: questi vanno all'INFERNO")
	get_tree().create_timer(INCIPIT, false).timeout.connect(_next_after_stamp)


func _new_soul() -> void:
	var diff := clampf(t_play / level_time, 0.0, 1.0)
	var name_s := ""
	var traits_s: Array = []
	if (rng.randf() < 0.2 and sorted_n > 1) or sorted_n == 3:
		if special_deck.is_empty():
			special_deck = SPECIAL.duplicate()
			special_deck.shuffle()
		var sp: Array = special_deck.pop_back()
		name_s = str(sp[0])
		traits_s = [sp[1], sp[2]]
	else:
		name_s = NAMES[rng.randi() % NAMES.size()] + ", " + str(rng.randi_range(19, 97)) + tr(" anni")
		var good_pool: Array = GOOD.duplicate()
		good_pool.shuffle()
		var roll := rng.randf()
		if roll < 0.45:
			traits_s = [sins[rng.randi() % sins.size()], good_pool[0]]
		elif roll < 0.7:
			# trappola: un "peccato" che NON e' nel decreto
			var others: Array = []
			for s in SINS_START + SINS_DECREE1 + SINS_DECREE2 + SINS_OTHER:
				if not (s in sins):
					others.append(s)
			traits_s = [others[rng.randi() % others.size()], good_pool[0]]
		else:
			traits_s = [good_pool[0], good_pool[1]]
		traits_s.shuffle()
	var hell := false
	for s in traits_s:
		if s in sins:
			hell = true
	cur = {"name": name_s, "traits": traits_s, "hell": hell}
	ui.name_s = name_s
	ui.traits = traits_s
	ui.number = number
	ui.stamp = 0
	ui.show_card = true
	display.text = "%05d" % number
	soul_lim = lerpf(5.5, 3.0, diff)
	soul_t = soul_lim
	Forme.sfx(self, "campanello.wav", -8.0)


func _sort(to_hell: bool) -> void:
	if cur.is_empty() or ui.stamp != 0:
		return
	var ok: bool = to_hell == bool(cur["hell"])
	ui.stamp = -1 if to_hell else 1
	ui.stamp_t = 0.0
	stamp_t = 0.25
	Forme.sfx(self, "timbro.wav", -2.0)
	if ok:
		ira = maxf(0.0, ira - 7.0)
		Forme.sfx(self, "giusto.wav", -12.0, 1.2)
	else:
		ira += 19.0
		hud.notice("SBAGLIATO! DIO TI GUARDA")
		Forme.sfx(self, "tuono.wav", -2.0)
		hud.say("Dio", ["Ma che fai?", "Ti rimando sulla Terra, eh.", "Anche Pietro si sbagliava, ma meno.", "Questa la scrivo nel registro."][rng.randi() % 4], Color(1.0, 0.9, 0.5))
	sorted_n += 1
	number += 1
	hud.set_meter(ira)
	var g: Node3D = souls.pop_front()
	leaving.append([g, -1.0 if not to_hell else 1.0, 0.0])
	souls.append(_ghost(sorted_n + 10))
	souls[souls.size() - 1].position = Vector3(0, 0.15, -2.2 - float(souls.size()) * 1.3)
	cur = {}
	if ira >= 100.0 and state == S.PLAY:
		_finish(false, "Dio si e' arrabbiato e ti ha rimandato sulla Terra.\nCon la mamma. Che ti aspettava sulla porta\ncon la parmigiana e il giubbotto.")
		return
	get_tree().create_timer(0.55, false).timeout.connect(_next_after_stamp)


func _next_after_stamp() -> void:
	if state == S.PLAY:
		_new_soul()


func _level_key(k: int) -> void:
	if k == KEY_A or k == KEY_LEFT:
		_sort(false)
	elif k == KEY_D or k == KEY_RIGHT:
		_sort(true)


func _on_mom_bad(_timeout: bool) -> void:
	ira += 4.0
	hud.set_meter(ira)


func _update_level(delta: float, diff: float) -> void:
	# decreti divini: la regola cambia durante il turno
	if decree == 0 and diff > 0.3:
		decree = 1
		for s in SINS_DECREE1:
			sins.append(s)
		_decree("Nuovo decreto: Tupperware e spoiler all'inferno.")
	elif decree == 1 and diff > 0.62:
		decree = 2
		sins.erase("Mette l'ananas sulla pizza")
		for s in SINS_DECREE2:
			sins.append(s)
		_decree("Dio ha assaggiato la pizza all'ananas. Perdonata. Ma gli applausi in aereo no.")
	if not cur.is_empty() and ui.stamp == 0:
		soul_t -= delta
		ui.wait = clampf(soul_t / soul_lim, 0.0, 1.0)
		if soul_t <= 0.0:
			ira += 15.0
			hud.set_meter(ira)
			hud.notice("L'ANIMA SI LAMENTA COL RESPONSABILE")
			soul_t = soul_lim * 0.6
			if ira >= 100.0:
				_finish(false, "La coda delle anime ha fatto un reclamo.\nDio ti ha licenziato. Anche da morto.\nLa mamma: \"Lo sapevo.\"")
	hud.set_stress(maxf(ansia / 100.0, clampf((ira - 50.0) / 50.0, 0.0, 1.0)))


func _decree(txt: String) -> void:
	ui.sins = sins
	ui.decree_flash = 3.0
	hud.say("Dio", txt, Color(1.0, 0.9, 0.5))
	Forme.sfx(self, "coro_decreto.wav", -4.0)


func _time_up() -> void:
	_finish(true, tr(win_text) + tr("\n\nAnime smistate: %d") % sorted_n)


func _animate(delta: float) -> void:
	_place_queue(minf(1.0, delta * 2.5))
	for g in souls:
		var sd: float = g.get_meta("seed")
		g.position.y = 0.15 + sin(t * 1.6 + sd) * 0.05
		g.rotation.z = sin(t * 1.1 + sd) * 0.04
	for i in range(leaving.size() - 1, -1, -1):
		var lv: Array = leaving[i]
		var g: Node3D = lv[0]
		lv[2] = float(lv[2]) + delta
		if float(lv[1]) < 0.0:
			# in paradiso: vola in alto a sinistra
			g.position += Vector3(-3.6, 2.2, -4.0) * delta
			g.scale = Vector3.ONE * maxf(0.01, 1.0 - float(lv[2]) * 0.3)
		else:
			# all'inferno: scivola a destra e sprofonda
			g.position += Vector3(3.6, -1.2 * float(lv[2]), -4.0) * delta
			g.rotation.z -= delta * 2.0
		if float(lv[2]) > 2.6:
			g.queue_free()
			leaving.remove_at(i)
	stamp_t = maxf(0.0, stamp_t - delta)
	var down := 1.0 if stamp_t > 0.1 else stamp_t / 0.1
	stamp_arm.position = Vector3(0.5, 1.2 - 0.13 * down, 0.25)
	fire.light_energy = 3.0 + sin(t * 13.0) * 0.6 + sin(t * 7.0) * 0.4
	gate_l.light_energy = 3.0 + sin(t * 1.5) * 0.3
	cam.position = Vector3(sin(t * 0.4) * 0.01, 1.45 + sin(t * 0.9) * 0.01, 0.9)
