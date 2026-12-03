extends "res://livello_base.gd"
# LIVELLO 7: IL FUNERALE (prima persona, seduto in seconda fila)
# Lo zio Gino e' morto. In chiesa succedono cose assurde e tu NON DEVI RIDERE.
# A ogni scena assurda compare un tasto (W / A / S / D): premilo in tempo per trattenerti.
# Sbagli o sei lento: la risata sale. Barra della risata piena = scoppi a ridere, game over.
# Intanto la mamma chiama (I / O / P), ovviamente.

const EYE := Vector3(-1.45, 1.24, 0.0)
const KEYS_QTE := [KEY_W, KEY_A, KEY_S, KEY_D]
const KEY_NAMES := ["W", "A", "S", "D"]
const TRICKS := ["PENSA ALLE TASSE", "MORDITI LA LINGUA", "PIZZICATI LA GAMBA", "TRATTIENI IL FIATO",
	"PENSA AL MUTUO", "GUARDA IL PAVIMENTO", "PENSA ALLA BOLLETTA", "FAI LA FACCIA TRISTE"]
const EVENTS := [
	["Il prete: \"Ricordiamo il caro... Gianni.\"   Si chiamava Gino.", "prete"],
	["Il cugino fa un selfie con la bara. Col flash.", "flash"],
	["Lo zio Gino ha appena visualizzato il gruppo di famiglia.", "ding"],
	["Qualcuno ha portato i palloncini BUON COMPLEANNO.", "palloncini"],
	["Alla zia cade la dentiera nel fazzoletto.", "zia"],
	["Un piccione entra e si posa sulla bara. Nessuno lo caccia.", "piccione"],
	["Il prete: \"Gino lascia tutto quello che aveva... al gatto.\"", "prete"],
	["La bara scricchiola. Tutti si girano. Verso di te.", "bara"],
	["Dalla borsa della nonna parte una suoneria reggaeton.", "suoneria"],
	["L'organista attacca la sigla di un cartone animato.", "organo"],
	["Entra la SECONDA famiglia dello zio Gino.", "girati"],
	["La foto sulla bara e' quella della patente. Pure da morto viene male.", "foto"],
	["Il becchino chiede chi paga. Accetta anche il contactless.", "girati"],
	["Partono gli applausi. Come quando atterra l'aereo.", "applausi"],
	["Il cugino chiede la password del wifi della chiesa.", "girati"],
	["La nonna sussurra fortissimo: \"IO L'AVEVO DETTO CHE FUMAVA\"", "girati"],
	["Il prete legge il testamento: \"...e a mio nipote: niente.\"", "prete"],
	["Il gatto entra in chiesa. Con l'aria di chi ha ereditato.", "gatto"],
]


class Qte extends Control:
	# il tasto da premere al volo, grande al centro, con il cerchio del tempo che si svuota
	var key_name := ""
	var trick := ""
	var frac := 0.0
	var result := 0          # 0 in corso, 1 preso, -1 mancato
	var t := 0.0
	var font_b: Font
	var font_m: Font

	func _process(delta: float) -> void:
		t += delta
		queue_redraw()

	func _draw() -> void:
		if key_name == "":
			return
		var c := Vector2(530, 420)
		var pop := 1.0 + maxf(0.0, 0.25 - t) * 1.6
		if result != 0:
			pop = 1.0 + sin(minf(t, 0.3) / 0.3 * PI) * 0.18
		var r := 62.0 * pop
		var col := Color(1.0, 0.85, 0.3)
		if result == 1:
			col = Color(0.4, 1.0, 0.5)
		elif result == -1:
			col = Color(1.0, 0.3, 0.25)
		# ombra, cerchio del tempo, tasto
		draw_circle(c + Vector2(0, 6), r + 14.0, Color(0, 0, 0, 0.35))
		draw_circle(c, r + 12.0, Color(0.06, 0.05, 0.07, 0.85))
		if result == 0:
			draw_arc(c, r + 6.0, -PI / 2.0, -PI / 2.0 + TAU * frac, 64, col, 7.0, true)
		var kr := Rect2(c - Vector2(42, 42) * pop, Vector2(84, 84) * pop)
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.95, 0.93, 0.88)
		sb.set_corner_radius_all(int(14 * pop))
		sb.shadow_color = Color(0, 0, 0, 0.5)
		sb.shadow_offset = Vector2(0, 6) * pop
		sb.border_color = col
		sb.set_border_width_all(4)
		draw_style_box(sb, kr)
		var fs := int(54 * pop)
		var ts := font_b.get_string_size(key_name, HORIZONTAL_ALIGNMENT_LEFT, -1, fs)
		draw_string(font_b, c + Vector2(-ts.x / 2.0, fs * 0.36), key_name, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(0.1, 0.08, 0.1))
		var tx := trick + "!" if result == 0 else ("TRATTENUTA!" if result == 1 else "PFFFFF...")
		var fs2 := 30
		var ts2 := font_b.get_string_size(tx, HORIZONTAL_ALIGNMENT_LEFT, -1, fs2)
		draw_string_outline(font_b, c + Vector2(-ts2.x / 2.0, r + 58.0), tx, HORIZONTAL_ALIGNMENT_LEFT, -1, fs2, 10, Color(0, 0, 0, 0.85))
		draw_string(font_b, c + Vector2(-ts2.x / 2.0, r + 58.0), tx, HORIZONTAL_ALIGNMENT_LEFT, -1, fs2, col)


var cam: Camera3D
var qte: Qte
var qte_layer: CanvasLayer
var laugh := 0.0
var ev_timer := 3.0
var ev_deck: Array = []
var qte_on := false
var qte_t := 0.0
var qte_lim := 2.0
var qte_key := 0
var qte_show := 0.0
var shake := 0.0
var snort := 0.0

var relatives: Array = []      # [nodo testa, rotazione base, nodo corpo]
var turn := 0.0                # 0..1: quanto i parenti sono girati verso di te
var priest: Node3D
var priest_arm: Node3D
var coffin: Node3D
var coffin_shake := 0.0
var flash: OmniLight3D
var flash_t := 0.0
var balloons: Array[Node3D] = []
var pigeon: Node3D
var cat: Node3D
var aunt_head: Node3D
var candles: Array[OmniLight3D] = []
var organ_t := 0.0


func _init() -> void:
	level_num = 7
	level_name = "IL FUNERALE"
	level_time = 60.0
	next_scene = "res://call3d.tscn"
	music_file = "musica_funerale.ogg"
	music_db = -12.0
	q_slow = 7.5
	q_fast = 4.5
	gap_min = 2.0
	gap_max = 3.4
	intro_text = "Lo zio Gino e' morto. Sei in seconda fila, vestito scuro.\nIn chiesa succedono cose assurde. NON DEVI RIDERE.\n\nW / A / S / D    premi il tasto che compare, per trattenerti\nI / O / P    rispondi alla mamma (sottovoce)\n\nSe la barra della risata si riempie: scoppi a ridere.\nResisti 60 secondi."
	win_text = "Funerale finito senza ridere.\nLo zio Gino sarebbe fiero di te.\nIl gatto ha ereditato tutto lo stesso."
	ansia_lose_text = "La mamma e' entrata in chiesa urlando il tuo nome.\nIl prete ha interrotto la messa per salutarla."
	mom_questions = [
		{"q": "Hai portato i fiori? Non quelli della tomba accanto, eh!", "a": ["Crisantemi freschi, mamma", "Li ho presi dalla tomba accanto", "Ho portato un cactus"], "good": 0},
		{"q": "Lo zio ti ha lasciato qualcosa? Chiedi al notaio!", "a": ["Ne parliamo dopo, mamma", "Ha lasciato tutto al gatto", "Solo i debiti"], "good": 0},
		{"q": "Hai fatto le condoglianze alla zia? Quella vera, non l'altra.", "a": ["Sì, a quella vera", "Ce n'è un'altra?", "Le ho mandato un vocale"], "good": 0},
		{"q": "Piangi un po', che sennò la gente parla.", "a": ["Sto piangendo, mamma", "Sto ridendo, è più forte di me", "Ho finito le lacrime nel 2020"], "good": 0},
		{"q": "Hai messo il vestito scuro o quello della cresima?", "a": ["Il vestito scuro, mamma", "Quello della cresima, mi sta corto", "Sono in tuta"], "good": 0},
		{"q": "Hai visto la cugina? È ingrassata, eh? Non dirle niente.", "a": ["Non dico niente, mamma", "Gliel'ho già detto", "Pure tu, mamma"], "good": 0},
		{"q": "Dopo c'è il rinfresco? Prendimi le paste.", "a": ["Ti tengo da parte i cannoli", "Ai funerali non c'è rinfresco", "Le ho già mangiate"], "good": 0},
		{"q": "Quando muoio io voglio più gente di così. Segnatelo.", "a": ["Faccio pure i volantini, mamma", "Mamma, non portarti sfiga", "Facciamo una diretta"], "good": 0},
		{"q": "Lo zio Gino ti voleva bene. Più di tuo padre.", "a": ["Lo so, mamma", "Lo dicevano tutti", "Che vuol dire, mamma??"], "good": 0},
		{"q": "Non ridere, che ti conosco.", "a": ["Sono serissimo, mamma", "Già fatto", "Pfff..."], "good": 0},
		{"q": "Chi c'è? C'è quella vipera della Carmela?", "a": ["Non l'ho vista, mamma", "Sì, in prima fila", "È lei che ha organizzato"], "good": 0},
	]


# ------------------------------------------------------------ scena

func _build_level() -> void:
	var env := make_env({
		"ambient_light_energy": 0.75, "tonemap_exposure": 1.3,
		"fog_enabled": true, "fog_light_color": Color(0.14, 0.1, 0.08), "fog_density": 0.02,
		"adjustment_saturation": 0.95,
	}, {
		"sky_top_color": Color(0.2, 0.17, 0.14), "sky_horizon_color": Color(0.3, 0.24, 0.18),
		"ground_bottom_color": Color(0.1, 0.08, 0.06), "ground_horizon_color": Color(0.25, 0.2, 0.15), "sky_energy_multiplier": 0.6,
	})
	if QUALITY >= 1:
		Forme.put(env, {"volumetric_fog_enabled": true, "volumetric_fog_density": 0.03, "volumetric_fog_albedo": Color(1.0, 0.93, 0.82),
			"volumetric_fog_anisotropy": 0.6, "volumetric_fog_length": 30.0})
	_build_church()
	_build_coffin()
	_build_people()
	cam = make_camera(62.0, 60.0)
	cam.position = EYE
	cam.rotation_degrees = Vector3(-2.0, -8.0, 0.0)
	add_child(cam)
	if QUALITY >= 1:
		var attr := CameraAttributesPractical.new()
		Forme.put(attr, {"dof_blur_far_enabled": true, "dof_blur_far_distance": 9.0, "dof_blur_far_transition": 8.0, "dof_blur_amount": 0.05})
		cam.attributes = attr
	flash = OmniLight3D.new()
	Forme.put(flash, {"light_color": Color(0.9, 0.95, 1.0), "light_energy": 0.0, "omni_range": 7.0, "shadow_enabled": false})
	flash.position = Vector3(1.6, 1.6, -2.4)
	add_child(flash)
	# luce calda di riempimento alle spalle (finestre del portone): i parenti non devono essere sagome nere
	var fill := OmniLight3D.new()
	Forme.put(fill, {"light_color": Color(1.0, 0.8, 0.58), "light_energy": 1.6, "omni_range": 9.0, "omni_attenuation": 0.8, "shadow_enabled": false})
	fill.position = Vector3(-1.0, 3.2, 2.2)
	add_child(fill)
	var fill2 := OmniLight3D.new()
	Forme.put(fill2, {"light_color": Color(1.0, 0.75, 0.5), "light_energy": 0.9, "omni_range": 8.0, "shadow_enabled": false})
	fill2.position = Vector3(0.5, 2.6, -1.8)
	add_child(fill2)


func _build_church() -> void:
	var floor_m := Forme.mat("chiesa_pavimento", "lastre", {"uv1_scale": Vector3(4, 4, 4), "albedo_color": Color(0.85, 0.8, 0.74)})
	var wall := Forme.mat("chiesa_muro", "intonaco_vecchio", {"uv1_triplanar": true, "uv1_scale": Vector3(0.3, 0.3, 0.3), "albedo_color": Color(0.92, 0.85, 0.74)})
	var stone := Forme.mat("chiesa_pietra", "lastre", {"uv1_triplanar": true, "uv1_scale": Vector3(0.5, 0.5, 0.5), "albedo_color": Color(0.78, 0.74, 0.68)})
	var wood := Forme.mat("panca", "noce", {"uv1_triplanar": true, "uv1_scale": Vector3(1.2, 1.2, 1.2), "roughness": 0.5, "clearcoat_enabled": true, "clearcoat": 0.3})
	var red := Forme.mat("tappeto_rosso", "velluto", {"albedo_color": Color(0.55, 0.06, 0.08), "uv1_scale": Vector3(2, 10, 2)})
	var gold := Forme.mat("oro_chiesa", "", {"albedo_color": Color(0.95, 0.72, 0.32), "metallic": 1.0, "roughness": 0.3})
	var white := Forme.mat("tovaglia_altare", "lino", {"albedo_color": Color(0.96, 0.94, 0.9)})
	# pavimento, tappeto della navata, muri, soffitto
	Forme.mi(self, Forme.plane(12, 30), floor_m, Vector3(0, 0, -6))
	Forme.mi(self, Forme.box(1.4, 0.01, 22), red, Vector3(0, 0.005, -3))
	for sx in [-1.0, 1.0]:
		Forme.mi(self, Forme.box(0.4, 9, 30), wall, Vector3(sx * 5.6, 4.5, -6))
		# colonne e finestre colorate
		for i in 4:
			var z := 3.0 - float(i) * 4.2
			Forme.mi(self, Forme.cyl(0.32, 0.36, 7.0, 24), stone, Vector3(sx * 4.8, 3.5, z))
			Forme.mi(self, Forme.box(0.9, 0.3, 0.9), stone, Vector3(sx * 4.8, 7.1, z))
			Forme.mi(self, Forme.box(0.8, 0.25, 0.8), stone, Vector3(sx * 4.8, 0.12, z))
			_vetrata(Vector3(sx * 5.38, 4.6, z - 2.1), sx, i)
	Forme.mi(self, Forme.box(12, 0.4, 30), wall, Vector3(0, 9.2, -6))
	# abside: muro di fondo, gradino, altare, croce
	Forme.mi(self, Forme.box(12, 9, 0.4), wall, Vector3(0, 4.5, -13.5))
	Forme.mi(self, Forme.box(10, 0.3, 4.5), stone, Vector3(0, 0.15, -11.2))
	Forme.mi(self, Forme.box(2.6, 1.0, 1.0), stone, Vector3(0, 0.8, -11.0))
	Forme.mi(self, Forme.box(2.8, 0.04, 1.1), white, Vector3(0, 1.32, -11.0))
	Forme.mi(self, Forme.box(0.12, 2.4, 0.08), gold, Vector3(0, 4.6, -13.25))
	Forme.mi(self, Forme.box(1.3, 0.12, 0.08), gold, Vector3(0, 5.2, -13.25))
	Forme.mi(self, Forme.box(4.6, 0.15, 0.1), gold, Vector3(0, 8.0, -13.25))
	# panche: la tua fila (z = 0) e quella davanti (z = -1.2), le altre dietro e avanti
	for row in 6:
		var z := 1.2 - float(row) * 1.2
		for sx in [-1.0, 1.0]:
			_pew(Vector3(sx * 2.25, 0, z), wood)
	# candelabri
	for p in [Vector3(-1.7, 0, -6.6), Vector3(1.7, 0, -6.6), Vector3(-1.2, 0.3, -10.6), Vector3(1.2, 0.3, -10.6)]:
		_candle(p, gold)


func _vetrata(pos: Vector3, side: float, i: int) -> void:
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode unshaded, cull_disabled;
uniform float seed = 0.0;
float h(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233)) + seed) * 43758.5453); }
void fragment() {
	vec2 uv = UV * vec2(1.0, 2.2);
	// celle di vetro colorato separate dal piombo
	vec2 g = uv * 4.0;
	vec2 id = floor(g + vec2(0.0, mod(floor(g.x), 2.0) * 0.5));
	vec2 f = fract(g + vec2(0.0, mod(floor(g.x), 2.0) * 0.5));
	float lead = smoothstep(0.0, 0.08, min(min(f.x, 1.0 - f.x), min(f.y, 1.0 - f.y)));
	float r = h(id);
	vec3 c = r < 0.25 ? vec3(0.9, 0.15, 0.12) : r < 0.5 ? vec3(0.15, 0.3, 0.95) : r < 0.75 ? vec3(0.98, 0.78, 0.2) : vec3(0.2, 0.7, 0.35);
	// arco in alto
	vec2 q = UV - vec2(0.5, 0.25);
	float arch = UV.y > 0.25 ? 1.0 : step(length(q * vec2(1.0, 2.2)), 0.5);
	ALBEDO = c * (0.6 + 0.4 * h(id + 3.1)) * lead * 2.4;
	ALPHA = arch;
	if (arch < 0.5) { discard; }
}
"""
	var m := ShaderMaterial.new()
	m.shader = sh
	m.set_shader_parameter("seed", float(i) * 3.7 + side)
	Forme.mi(self, Forme.quad(1.1, 2.6), m, pos, Vector3(0, -side * 90.0, 0), Vector3.ONE, false)
	# raggio di luce che entra dalla finestra (si vede nella nebbia volumetrica)
	var sp := SpotLight3D.new()
	sp.position = pos + Vector3(-side * 0.2, 0.6, 0)
	sp.look_at(pos + Vector3(-side * 4.5, -4.6, 1.2), Vector3.UP)
	Forme.put(sp, {"light_color": Color(1.0, 0.85, 0.6), "light_energy": 2.5, "spot_range": 10.0, "spot_angle": 16.0,
		"shadow_enabled": false, "light_volumetric_fog_energy": 2.5})
	add_child(sp)


func _pew(p: Vector3, wood: Material) -> void:
	Forme.mi(self, Forme.box(2.7, 0.07, 0.42), wood, p + Vector3(0, 0.46, 0))
	Forme.mi(self, Forme.box(2.7, 0.55, 0.05), wood, p + Vector3(0, 0.78, 0.22), Vector3(-8, 0, 0))
	Forme.mi(self, Forme.box(2.7, 0.04, 0.12), wood, p + Vector3(0, 1.06, 0.25))
	for sx in [-1.0, 1.0]:
		Forme.mi(self, Forme.box(0.06, 1.0, 0.6), wood, p + Vector3(sx * 1.36, 0.5, 0.05))
	# inginocchiatoio
	Forme.mi(self, Forme.box(2.6, 0.08, 0.16), wood, p + Vector3(0, 0.16, -0.5))


func _candle(p: Vector3, gold: Material) -> void:
	Forme.mi(self, Forme.cyl(0.05, 0.14, 1.4, 16), gold, p + Vector3(0, 0.7, 0))
	Forme.mi(self, Forme.cyl(0.11, 0.07, 0.06, 16), gold, p + Vector3(0, 1.42, 0))
	var wax := Forme.mat("cera", "", {"albedo_color": Color(0.97, 0.94, 0.86), "roughness": 0.4, "subsurf_scatter_enabled": true, "subsurf_scatter_strength": 0.6})
	Forme.mi(self, Forme.cyl(0.035, 0.035, 0.36, 12), wax, p + Vector3(0, 1.63, 0))
	var flame := Forme.mat("fiamma", "", {"albedo_color": Color(1.0, 0.7, 0.3), "emission_enabled": true, "emission": Color(1.0, 0.55, 0.2), "emission_energy_multiplier": 4.0, "shading_mode": BaseMaterial3D.SHADING_MODE_UNSHADED})
	Forme.mi(self, Forme.sphere(0.022, 8), flame, p + Vector3(0, 1.86, 0), Vector3.ZERO, Vector3(1, 2.0, 1), false)
	var l := OmniLight3D.new()
	l.position = p + Vector3(0, 1.95, 0)
	Forme.put(l, {"light_color": Color(1.0, 0.68, 0.38), "light_energy": 1.4, "omni_range": 5.5, "shadow_enabled": QUALITY >= 1, "light_volumetric_fog_energy": 0.4})
	add_child(l)
	candles.append(l)


func _build_coffin() -> void:
	var wood := Forme.mat("bara", "noce", {"uv1_triplanar": true, "uv1_scale": Vector3(1.4, 1.4, 1.4), "roughness": 0.25, "clearcoat_enabled": true, "clearcoat": 0.9})
	var gold := Forme.mat("oro_chiesa", "", {})
	var cloth := Forme.mat("drappo", "velluto", {"albedo_color": Color(0.2, 0.05, 0.25)})
	var stand := Node3D.new()
	add_child(stand)
	stand.position = Vector3(0, 0, -6.4)
	Forme.mi(stand, Forme.box(0.8, 0.62, 2.0), cloth, Vector3(0, 0.31, 0))
	coffin = Node3D.new()
	coffin.position = Vector3(0, 0.62, 0)
	stand.add_child(coffin)
	# bara a sei lati (piu' larga alle spalle)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var outline := [Vector2(-0.22, 1.05), Vector2(0.22, 1.05), Vector2(0.36, 0.55), Vector2(0.26, -1.05), Vector2(-0.26, -1.05), Vector2(-0.36, 0.55)]
	var hgt := 0.55
	for i in 6:
		var a: Vector2 = outline[i]
		var b: Vector2 = outline[(i + 1) % 6]
		var n := Vector3(b.y - a.y, 0, -(b.x - a.x)).normalized()
		for v in [Vector3(a.x, 0, a.y), Vector3(b.x, 0, b.y), Vector3(b.x, hgt, b.y), Vector3(a.x, 0, a.y), Vector3(b.x, hgt, b.y), Vector3(a.x, hgt, a.y)]:
			st.set_normal(-n)
			st.set_uv(Vector2(v.x + v.z, v.y))
			st.add_vertex(v)
	for i in range(1, 5):
		for v in [Vector3(outline[0].x, hgt, outline[0].y), Vector3(outline[i + 1].x, hgt, outline[i + 1].y), Vector3(outline[i].x, hgt, outline[i].y)]:
			st.set_normal(Vector3.UP)
			st.set_uv(Vector2(v.x, v.z))
			st.add_vertex(v)
	Forme.mi(coffin, st.commit(), wood)
	for z in [-0.6, 0.2]:
		for sx in [-1.0, 1.0]:
			Forme.mi(coffin, Forme.cyl(0.015, 0.015, 0.3, 8), gold, Vector3(sx * 0.35, 0.28, z), Vector3(90, 0, 0))
	# fiori sulla bara
	var leaf := Forme.mat("corona", "", {"albedo_color": Color(0.16, 0.35, 0.14), "roughness": 0.8})
	var fl_w := Forme.mat("fiori_corona", "", {"albedo_color": Color(0.95, 0.95, 0.9), "roughness": 0.7})
	var fl_y := Forme.mat("fiori_gialli", "", {"albedo_color": Color(1.0, 0.8, 0.2), "roughness": 0.7})
	Forme.mi(coffin, Forme.sphere(1.0, 12), leaf, Vector3(0, hgt + 0.04, 0.1), Vector3.ZERO, Vector3(0.24, 0.07, 0.5))
	for k in 16:
		var fx := rng.randf_range(-0.18, 0.18)
		var fz := rng.randf_range(-0.3, 0.5)
		Forme.mi(coffin, Forme.sphere(0.04, 8), fl_w if k % 3 else fl_y, Vector3(fx, hgt + 0.09, fz))
	# corone di fiori sui cavalletti, con la fascia
	for sx in [-1.0, 1.0]:
		var w := Node3D.new()
		w.position = Vector3(sx * 1.05, 0, -6.0)
		add_child(w)
		Forme.mi(w, Forme.cyl(0.01, 0.01, 1.2, 6), gold, Vector3(0, 0.6, 0.15), Vector3(-10, 0, 0))
		var tor := TorusMesh.new()
		tor.inner_radius = 0.22
		tor.outer_radius = 0.36
		Forme.mi(w, tor, leaf, Vector3(0, 1.3, 0), Vector3(80, 0, 0))
		for k in 14:
			var a := TAU * float(k) / 14.0
			Forme.mi(w, Forme.sphere(0.05, 8), fl_w if k % 2 else fl_y, Vector3(cos(a) * 0.29, 1.3 + sin(a) * 0.29, 0.05))
		var band := Forme.mat("fascia_corona", "raso", {"albedo_color": Color(0.85, 0.85, 0.88)})
		Forme.mi(w, Forme.box(0.12, 0.6, 0.01), band, Vector3(0, 1.0, 0.08), Vector3(0, 0, 8))
		var l := Label3D.new()
		Forme.put(l, {"text": "I NIPOTI" if sx < 0 else "IL GATTO", "font_size": 26, "pixel_size": 0.003,
			"modulate": Color(0.8, 0.65, 0.2), "outline_size": 0, "shaded": true})
		l.position = Vector3(0, 1.0, 0.09)
		l.rotation_degrees = Vector3(0, 0, 90 + 8)
		w.add_child(l)
	# la foto dello zio Gino sul cavalletto
	var easel := Node3D.new()
	easel.position = Vector3(1.45, 0, -5.4)
	easel.rotation_degrees = Vector3(0, -25, 0)
	add_child(easel)
	var ew := Forme.mat("cavalletto", "legno", {"albedo_color": Color(0.5, 0.36, 0.22)})
	for sx in [-1.0, 1.0]:
		Forme.mi(easel, Forme.box(0.035, 1.5, 0.035), ew, Vector3(sx * 0.22, 0.72, 0), Vector3(-8, 0, -sx * 6.0))
	Forme.mi(easel, Forme.box(0.035, 1.4, 0.035), ew, Vector3(0, 0.66, -0.25), Vector3(14, 0, 0))
	var frame := Forme.mat("cornice_foto", "", {"albedo_color": Color(0.12, 0.1, 0.09), "roughness": 0.3, "clearcoat_enabled": true})
	Forme.mi(easel, Forme.box(0.56, 0.7, 0.03), frame, Vector3(0, 1.32, 0.04), Vector3(-8, 0, 0))
	var photo := Forme.mat("foto_zio", "zio_gino", {"roughness": 0.25, "clearcoat_enabled": true, "clearcoat": 0.8})
	Forme.mi(easel, Forme.quad(0.48, 0.62), photo, Vector3(0, 1.32, 0.058), Vector3(-8, 0, 0), Vector3.ONE, false)
	var ribbon := Forme.mat("nastro_lutto", "", {"albedo_color": Color(0.02, 0.02, 0.02)})
	Forme.mi(easel, Forme.box(0.06, 0.3, 0.005), ribbon, Vector3(0.22, 1.56, 0.062), Vector3(-8, 0, 45))


# un parente seduto, visto da dietro: busto, spalle, testa, capelli (o pelata, o cappello)
func _relative(p: Vector3, coat: Color, hair: Color, style: String, tall: float = 1.0) -> Node3D:
	var n := Node3D.new()
	n.position = p
	add_child(n)
	var cm := Forme.mat("cappotto_%s" % coat.to_html(), "velluto", {"albedo_color": coat, "uv1_scale": Vector3(3, 3, 3)})
	var skin := Forme.mat("pelle_persona", "pelle_umana", {"subsurf_scatter_enabled": true, "subsurf_scatter_strength": 0.4})
	var hm := Forme.mat("capelli_%s" % hair.to_html(), "capelli", {"albedo_color": hair, "uv1_scale": Vector3(2, 2, 2)})
	Forme.mi(n, Forme.capsule(0.21 * tall, 0.7 * tall), cm, Vector3(0, 0.82 * tall, 0), Vector3.ZERO, Vector3(1.15, 1, 0.8))
	Forme.mi(n, Forme.sphere(1.0, 16), cm, Vector3(0, 1.08 * tall, 0), Vector3.ZERO, Vector3(0.26, 0.1, 0.17))
	Forme.mi(n, Forme.cyl(0.05, 0.055, 0.12), skin, Vector3(0, 1.2 * tall, 0))
	var head := Node3D.new()
	head.position = Vector3(0, 1.34 * tall, 0)
	n.add_child(head)
	Forme.mi(head, Forme.sphere(1.0, 20), skin, Vector3.ZERO, Vector3.ZERO, Vector3(0.095, 0.115, 0.105))
	for sx in [-1.0, 1.0]:
		Forme.mi(head, Forme.sphere(1.0, 10), skin, Vector3(sx * 0.095, 0, -0.005), Vector3.ZERO, Vector3(0.018, 0.03, 0.02))
	match style:
		"pelato":
			Forme.mi(head, Forme.sphere(1.0, 16), hm, Vector3(0, -0.03, 0.02), Vector3.ZERO, Vector3(0.1, 0.07, 0.1))
		"chignon":
			Forme.mi(head, Forme.sphere(1.0, 18), hm, Vector3(0, 0.02, 0.012), Vector3.ZERO, Vector3(0.104, 0.12, 0.112))
			Forme.mi(head, Forme.sphere(0.06, 14), hm, Vector3(0, 0.07, 0.1))
		"velo":
			var veil := Forme.mat("velo_nero", "", {"albedo_color": Color(0.03, 0.03, 0.035), "roughness": 0.6})
			Forme.mi(head, Forme.sphere(1.0, 18), veil, Vector3(0, 0.01, 0.01), Vector3.ZERO, Vector3(0.112, 0.13, 0.118))
			Forme.mi(head, Forme.cyl(0.11, 0.18, 0.3, 18), veil, Vector3(0, -0.13, 0.02))
		"cappello":
			var hat := Forme.mat("cappello", "velluto", {"albedo_color": Color(0.08, 0.08, 0.09)})
			Forme.mi(head, Forme.cyl(0.15, 0.15, 0.015, 24), hat, Vector3(0, 0.07, 0))
			Forme.mi(head, Forme.cyl(0.09, 0.1, 0.1, 24), hat, Vector3(0, 0.12, 0))
		_:
			Forme.mi(head, Forme.sphere(1.0, 18), hm, Vector3(0, 0.025, 0.012), Vector3.ZERO, Vector3(0.102, 0.11, 0.11))
	relatives.append([head, head.rotation.y, n])
	return head


func _build_people() -> void:
	# fila davanti (si girano a guardarti quando ridi)
	_relative(Vector3(-3.0, 0, -1.25), Color(0.08, 0.08, 0.1), Color(0.75, 0.75, 0.78), "pelato")
	_relative(Vector3(-2.1, 0, -1.3), Color(0.1, 0.07, 0.08), Color(0.25, 0.15, 0.1), "chignon", 0.95)
	_relative(Vector3(-0.35, 0, -1.25), Color(0.06, 0.06, 0.07), Color(0.12, 0.08, 0.05), "", 1.05)
	_relative(Vector3(1.4, 0, -1.25), Color(0.05, 0.05, 0.06), Color(0.1, 0.1, 0.1), "cappello", 1.05)
	_relative(Vector3(2.4, 0, -1.3), Color(0.12, 0.1, 0.12), Color(0.9, 0.9, 0.92), "velo", 0.9)
	# la tua fila: la zia che piange (alla tua sinistra)
	aunt_head = _relative(Vector3(-2.45, 0, 0.05), Color(0.1, 0.06, 0.1), Color(0.55, 0.3, 0.25), "chignon", 0.95)
	# file piu' avanti
	_relative(Vector3(-2.6, 0, -2.45), Color(0.07, 0.07, 0.08), Color(0.3, 0.2, 0.12), "")
	_relative(Vector3(-1.5, 0, -2.5), Color(0.09, 0.08, 0.08), Color(0.8, 0.8, 0.8), "velo", 0.9)
	_relative(Vector3(2.0, 0, -2.45), Color(0.06, 0.06, 0.07), Color(0.15, 0.1, 0.06), "pelato")
	_relative(Vector3(2.9, 0, -2.5), Color(0.1, 0.08, 0.09), Color(0.2, 0.12, 0.08), "chignon")
	_relative(Vector3(-2.2, 0, -3.65), Color(0.07, 0.07, 0.08), Color(0.12, 0.1, 0.08), "cappello")
	_relative(Vector3(1.5, 0, -3.7), Color(0.08, 0.06, 0.08), Color(0.4, 0.25, 0.18), "", 0.95)
	# il prete, dietro l'altare
	priest = Node3D.new()
	priest.position = Vector3(0, 0.3, -11.7)
	add_child(priest)
	var robe := Forme.mat("tonaca", "lino", {"albedo_color": Color(0.35, 0.12, 0.45)})
	var robe_w := Forme.mat("camice", "lino", {"albedo_color": Color(0.96, 0.95, 0.92)})
	var skin := Forme.mat("pelle_persona", "pelle_umana", {})
	Forme.mi(priest, Forme.cyl(0.24, 0.4, 1.45, 20), robe_w, Vector3(0, 0.72, 0))
	Forme.mi(priest, Forme.box(0.5, 1.0, 0.06), robe, Vector3(0, 1.0, 0.25))
	Forme.mi(priest, Forme.sphere(1.0, 16), robe_w, Vector3(0, 1.45, 0), Vector3.ZERO, Vector3(0.3, 0.13, 0.2))
	Forme.mi(priest, Forme.sphere(1.0, 18), skin, Vector3(0, 1.68, 0), Vector3.ZERO, Vector3(0.1, 0.12, 0.11))
	var grey := Forme.mat("capelli_grigi", "capelli", {"albedo_color": Color(0.7, 0.7, 0.72)})
	Forme.mi(priest, Forme.sphere(1.0, 16), grey, Vector3(0, 1.67, -0.02), Vector3.ZERO, Vector3(0.105, 0.09, 0.105))
	var glasses := Forme.mat("occhiali", "", {"albedo_color": Color(0.05, 0.05, 0.05), "metallic": 0.5})
	for sx in [-1.0, 1.0]:
		var tor := TorusMesh.new()
		tor.inner_radius = 0.022
		tor.outer_radius = 0.03
		Forme.mi(priest, tor, glasses, Vector3(sx * 0.04, 1.7, 0.1), Vector3(90, 0, 0))
	priest_arm = Node3D.new()
	priest_arm.position = Vector3(0.28, 1.4, 0)
	priest.add_child(priest_arm)
	Forme.mi(priest_arm, Forme.capsule(0.06, 0.6), robe_w, Vector3(0, -0.25, 0.05))
	Forme.mi(priest_arm, Forme.sphere(0.05, 10), skin, Vector3(0, -0.55, 0.08))
	# il piccione e il gatto (compaiono con gli eventi)
	var grey_b := Forme.mat("piccione", "pile", {"albedo_color": Color(0.5, 0.52, 0.58)})
	pigeon = Node3D.new()
	add_child(pigeon)
	Forme.mi(pigeon, Forme.sphere(1.0, 14), grey_b, Vector3.ZERO, Vector3.ZERO, Vector3(0.08, 0.07, 0.13))
	Forme.mi(pigeon, Forme.sphere(0.045, 12), grey_b, Vector3(0, 0.07, 0.1))
	var beak := Forme.mat("aquila_becco", "", {"albedo_color": Color(1.0, 0.75, 0.1)})
	Forme.mi(pigeon, Forme.cyl(0.0, 0.012, 0.035, 6), beak, Vector3(0, 0.07, 0.15), Vector3(90, 0, 0))
	Forme.mi(pigeon, Forme.box(0.08, 0.015, 0.1), grey_b, Vector3(0, 0.01, -0.14))
	pigeon.visible = false
	var fur := Forme.mat("gatto", "pile", {"albedo_color": Color(0.95, 0.55, 0.2), "uv1_scale": Vector3(3, 3, 3)})
	cat = Node3D.new()
	add_child(cat)
	Forme.mi(cat, Forme.capsule(0.11, 0.45), fur, Vector3(0, 0.2, 0), Vector3(90, 0, 0))
	Forme.mi(cat, Forme.sphere(0.1, 14), fur, Vector3(0, 0.32, 0.25))
	for sx in [-1.0, 1.0]:
		Forme.mi(cat, Forme.cyl(0.0, 0.035, 0.07, 6), fur, Vector3(sx * 0.05, 0.42, 0.25))
		for sz in [-1.0, 1.0]:
			Forme.mi(cat, Forme.cyl(0.025, 0.025, 0.16, 8), fur, Vector3(sx * 0.06, 0.08, sz * 0.14))
	Forme.mi(cat, Forme.cyl(0.015, 0.02, 0.35, 8), fur, Vector3(0, 0.38, -0.3), Vector3(-30, 0, 0))
	cat.visible = false


# ------------------------------------------------------------ HUD

func _after_hud() -> void:
	hud.show_meter("RISATA TRATTENUTA", Color(1.0, 0.82, 0.25))
	hud.set_meter(0.0)
	qte_layer = CanvasLayer.new()
	qte_layer.layer = 4
	add_child(qte_layer)
	qte = Qte.new()
	qte.size = Vector2(1280, 720)
	qte.mouse_filter = Control.MOUSE_FILTER_IGNORE
	qte.font_b = load("res://assets/font/Poppins-Bold.ttf")
	qte.font_m = load("res://assets/font/Poppins-Medium.ttf")
	qte_layer.add_child(qte)
	var amb := Forme.player(self, "chiesa.ogg", -16.0, true)
	amb.play()


func _on_start() -> void:
	ev_timer = 2.5


# ------------------------------------------------------------ eventi e tasti

func _event() -> void:
	if ev_deck.is_empty():
		ev_deck = EVENTS.duplicate()
		ev_deck.shuffle()
	var ev: Array = ev_deck.pop_back()
	hud.say("", str(ev[0]), Color(1.0, 0.92, 0.75))
	_effect(str(ev[1]))
	var i := rng.randi_range(0, 3)
	qte_key = KEYS_QTE[i]
	qte.key_name = KEY_NAMES[i]
	qte.trick = TRICKS[rng.randi() % TRICKS.size()]
	qte.result = 0
	qte.t = 0.0
	qte_on = true
	var diff := clampf(t_play / level_time, 0.0, 1.0)
	qte_lim = lerpf(2.1, 1.25, diff)
	qte_t = qte_lim
	Forme.sfx(self, "tic.wav", -8.0, 1.3)


func _effect(id: String) -> void:
	match id:
		"flash":
			flash_t = 0.35
			Forme.sfx(self, "click.wav", -2.0, 0.7)
		"ding":
			for k in 4:
				get_tree().create_timer(0.15 * k, false).timeout.connect(func(): Forme.sfx(self, "ding.wav", -6.0, rng.randf_range(0.9, 1.2)))
		"palloncini":
			_balloons()
		"zia":
			aunt_head.rotation.x = 0.5
		"piccione":
			pigeon.visible = true
			pigeon.position = Vector3(3.5, 3.5, -4.0)
		"bara":
			coffin_shake = 1.0
			Forme.sfx(self, "scricchiolio.wav", -2.0)
			turn = 1.0
		"suoneria":
			Forme.sfx(self, "suoneria.wav", -6.0)
		"organo":
			organ_t = 3.0
			Forme.sfx(self, "organo_cartone.wav", -4.0)
			if music != null:
				music.volume_db = -40.0
		"girati":
			turn = 1.0
		"foto":
			pass
		"applausi":
			Forme.sfx(self, "applausi.wav", -5.0)
		"gatto":
			cat.visible = true
			cat.position = Vector3(0.3, 0, 2.5)
		"prete":
			priest_arm.rotation.z = 1.2


func _balloons() -> void:
	var cols := [Color(1, 0.2, 0.3), Color(0.2, 0.6, 1.0), Color(1.0, 0.85, 0.15), Color(0.3, 0.9, 0.4), Color(0.9, 0.3, 0.9)]
	for k in 5:
		var b := Node3D.new()
		add_child(b)
		b.position = Vector3(-0.6 + float(k) * 0.3, 1.4, -6.0 + rng.randf_range(-0.3, 0.3))
		var m := Forme.mat("palloncino_%d" % k, "", {"albedo_color": cols[k], "roughness": 0.15, "clearcoat_enabled": true, "clearcoat": 1.0})
		Forme.mi(b, Forme.sphere(1.0, 16), m, Vector3.ZERO, Vector3.ZERO, Vector3(0.17, 0.21, 0.17))
		var str_m := Forme.mat("filo_palloncino", "", {"albedo_color": Color(0.9, 0.9, 0.9)})
		Forme.mi(b, Forme.cyl(0.003, 0.003, 0.8, 4), str_m, Vector3(0, -0.6, 0))
		balloons.append(b)
	var l := Label3D.new()
	Forme.put(l, {"text": "BUON\nCOMPLEANNO!", "font_size": 48, "pixel_size": 0.004, "modulate": Color(1, 0.9, 0.3), "outline_size": 12, "outline_modulate": Color(0.6, 0.1, 0.3)})
	l.position = Vector3(0, 0.5, 0)
	balloons[2].add_child(l)


func _qte_done(ok: bool) -> void:
	qte_on = false
	qte.result = 1 if ok else -1
	qte.t = 0.0
	qte_show = 0.9
	if ok:
		laugh += 4.0
		Forme.sfx(self, "giusto.wav", -14.0, 1.4)
	else:
		laugh += 26.0
		snort = 1.0
		turn = 1.0
		shake = 1.0
		Forme.sfx(self, "pfff.wav", -2.0, rng.randf_range(0.9, 1.15))
	_laugh_check()


func _laugh_check() -> void:
	laugh = clampf(laugh, 0.0, 100.0)
	hud.set_meter(laugh)
	if laugh >= 100.0 and state == S.PLAY:
		Forme.sfx(self, "risata.wav", 0.0)
		_finish(false, "Sei scoppiato a ridere sulla bara dello zio Gino.\nLa zia ti ha tolto dal testamento.\nE anche dal gruppo di famiglia.")


func _level_key(k: int) -> void:
	if not qte_on:
		if k in KEYS_QTE:
			laugh += 3.0   # agitarsi a vuoto fa ridere uguale
			_laugh_check()
		return
	if k in KEYS_QTE:
		_qte_done(k == qte_key)


func _on_mom_bad(_timeout: bool) -> void:
	# il telefono in chiesa: tutti si girano
	turn = 1.0
	laugh += 8.0
	_laugh_check()


func _update_level(delta: float, diff: float) -> void:
	if qte_on:
		qte_t -= delta
		qte.frac = clampf(qte_t / qte_lim, 0.0, 1.0)
		if qte_t <= 0.0:
			_qte_done(false)
	else:
		ev_timer -= delta
		if ev_timer <= 0.0:
			_event()
			ev_timer = rng.randf_range(2.6, 4.0) - diff * 1.0
	laugh = maxf(0.0, laugh - delta * 2.2)
	hud.set_meter(laugh)
	hud.set_stress(maxf(ansia / 100.0, clampf((laugh - 50.0) / 50.0, 0.0, 1.0)))


func _animate(delta: float) -> void:
	if qte_show > 0.0:
		qte_show -= delta
		if qte_show <= 0.0 and not qte_on:
			qte.key_name = ""
	if state != S.PLAY and qte.key_name != "" and qte_show <= 0.0:
		qte.key_name = ""
	turn = maxf(0.0, turn - delta * 0.45)
	shake = maxf(0.0, shake - delta * 2.0)
	snort = maxf(0.0, snort - delta * 1.5)
	# parenti che si girano a guardarti male
	var tt := smoothstep(0.0, 0.4, turn)
	for r in relatives:
		var head: Node3D = r[0]
		var body: Node3D = r[2]
		var to_me := atan2(EYE.x - body.position.x, EYE.z - body.position.z)
		head.rotation.y = lerpf(float(r[1]), clampf(to_me, -2.2, 2.2), tt * 0.85)
		head.rotation.z = sin(t * 0.7 + body.position.x) * 0.03
	# la zia: singhiozzi
	if aunt_head.rotation.x > 0.0:
		aunt_head.rotation.x = maxf(0.0, aunt_head.rotation.x - delta * 0.2)
	aunt_head.position.y = 1.34 * 0.95 + absf(sin(t * 9.0)) * 0.008
	# prete che gesticola
	priest_arm.rotation.z = lerpf(priest_arm.rotation.z, 0.35 + sin(t * 1.7) * 0.25, minf(1.0, delta * 1.5))
	priest.rotation.y = sin(t * 0.4) * 0.15
	# bara che trema
	coffin_shake = maxf(0.0, coffin_shake - delta * 0.8)
	coffin.rotation.z = sin(t * 40.0) * 0.02 * coffin_shake
	# flash
	flash_t = maxf(0.0, flash_t - delta)
	flash.light_energy = 14.0 if flash_t > 0.25 else 0.0
	for b in balloons:
		b.position.y = minf(b.position.y + delta * 0.25, 7.5)
		b.rotation.z = sin(t * 1.3 + b.position.x * 5.0) * 0.15
	if pigeon.visible:
		var tgt := Vector3(0.05, 1.28, -6.2)
		pigeon.position = pigeon.position.lerp(tgt, minf(1.0, delta * 1.8))
		pigeon.rotation.y = PI * 0.5
		pigeon.rotation.x = sin(t * 6.0) * 0.15 if pigeon.position.distance_to(tgt) < 0.05 else 0.0
	if cat.visible:
		cat.position.z = maxf(cat.position.z - delta * 0.6, -4.6)
		cat.rotation.y = PI
	if organ_t > 0.0:
		organ_t -= delta
		if organ_t <= 0.0 and music != null:
			music.volume_db = music_db
	for i in candles.size():
		candles[i].light_energy = 1.4 + sin(t * 11.0 + float(i) * 2.0) * 0.12 + sin(t * 23.0 + float(i)) * 0.06
	# la testa: respiro, e quando trattieni le risate ti scuoti tutto
	var lf := clampf((laugh - 40.0) / 60.0, 0.0, 1.0)
	var jig := sin(t * 38.0) * (0.004 * lf + 0.02 * snort) + rng.randf_range(-1, 1) * shake * 0.01
	cam.position = EYE + Vector3(0, sin(t * 1.4) * 0.006 + jig, 0)
	cam.rotation = Vector3(deg_to_rad(-2.0) + jig * 1.5, deg_to_rad(-8.0) + sin(t * 0.3) * 0.02, jig)
