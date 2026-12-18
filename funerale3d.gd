extends "res://livello_base.gd"
# LIVELLO 7: IL FUNERALE (prima persona, seduto in seconda fila)
# Lo zio Gino e' morto. In chiesa succedono cose assurde e tu NON DEVI RIDERE.
# A ogni scena assurda compare un tasto (W / A / S / D): premilo in tempo per trattenerti.
# Sbagli o sei lento: la risata sale. Barra della risata piena = scoppi a ridere, game over.
# Intanto la mamma chiama (I / O / P), ovviamente.

const Ragazza := preload("res://ragazza.gd")
const Pub := preload("res://pub_asset.gd")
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
		var tx := tr(trick) + "!" if result == 0 else (tr("TRATTENUTA!") if result == 1 else tr("PFFFFF..."))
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
var priest_rag: Node3D
var coffin: Node3D
var coffin_shake := 0.0
var flash: OmniLight3D
var flash_t := 0.0
var balloons: Array[Node3D] = []
var pigeon: Node3D
var cat: Node3D
var aunt_head: Node3D
var aunt_sob := 0.0
var candles: Array[OmniLight3D] = []
var organ_t := 0.0


func _init() -> void:
	level_num = 7
	level_name = "IL FUNERALE"
	level_time = 60.0
	next_scene = "res://call3d.tscn"
	music_file = "musica_funerale.ogg"
	music_db = -12.0
	q_slow = 5.2
	q_fast = 3.0
	gap_min = 1.2
	gap_max = 2.2
	intro_text = "Lo zio Gino e' morto. Sei in seconda fila, vestito scuro.\nIn chiesa succedono cose assurde. NON DEVI RIDERE.\n\nW / A / S / D    premi il tasto che compare, per trattenerti\nI / O / P (1 / 2 / 3)    rispondi alla mamma (sottovoce)\n\nSe la barra della risata si riempie: scoppi a ridere.\nResisti 60 secondi."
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
	dof_lontano = 14.0   # si sta seduti in chiesa: lo sfondo lontano leggermente sfocato
	var env := make_env({
		"ambient_light_energy": 0.5, "tonemap_exposure": 1.2, "adjustment_contrast": 1.12,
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
	Forme.put(fill, {"light_color": Color(1.0, 0.8, 0.58), "light_energy": 1.8, "omni_range": 9.0, "omni_attenuation": 0.9, "shadow_enabled": QUALITY >= 1, "shadow_blur": 1.5, "light_size": 0.25})
	fill.position = Vector3(-1.0, 3.2, 2.2)
	add_child(fill)
	var fill2 := OmniLight3D.new()
	Forme.put(fill2, {"light_color": Color(1.0, 0.75, 0.5), "light_energy": 0.9, "omni_range": 8.0, "shadow_enabled": false})
	fill2.position = Vector3(0.5, 2.6, -1.8)
	add_child(fill2)


func _build_church() -> void:
	var floor_m := Forme.mat("chiesa_pavimento", "marmo_scacchi", {"uv1_scale": Vector3(6, 15, 6)})
	var wall := Forme.mat("chiesa_muro", "intonaco_vecchio", {"uv1_triplanar": true, "uv1_scale": Vector3(0.3, 0.3, 0.3), "albedo_color": Color(0.93, 0.86, 0.74)})
	var stone := Forme.mat("chiesa_pietra", "lastre", {"uv1_triplanar": true, "uv1_scale": Vector3(0.5, 0.5, 0.5), "albedo_color": Color(0.82, 0.78, 0.72)})
	var marble := Forme.mat("chiesa_marmo_rosso", "marmo", {"uv1_triplanar": true, "uv1_scale": Vector3(0.4, 0.4, 0.4), "albedo_color": Color(0.72, 0.42, 0.38), "roughness": 0.2, "clearcoat_enabled": true})
	var wood := Forme.mat("panca", "noce", {"uv1_triplanar": true, "uv1_scale": Vector3(1.2, 1.2, 1.2), "roughness": 0.5, "clearcoat_enabled": true, "clearcoat": 0.3})
	var beam := Forme.mat("trave_chiesa", "noce", {"uv1_triplanar": true, "uv1_scale": Vector3(0.5, 0.5, 0.5), "albedo_color": Color(0.6, 0.45, 0.35)})
	var red := Forme.mat("tappeto_rosso", "velluto", {"albedo_color": Color(0.55, 0.06, 0.08), "uv1_scale": Vector3(2, 10, 2)})
	var gold := Forme.mat("oro_chiesa", "", {"albedo_color": Color(0.95, 0.72, 0.32), "metallic": 1.0, "roughness": 0.3})
	var white := Forme.mat("tovaglia_altare", "lino", {"albedo_color": Color(0.96, 0.94, 0.9)})
	var stars := Forme.mat("volta_stelle", "cielo_stelle", {"uv1_scale": Vector3(3, 2, 1)})
	# pavimento, intonaco e pietra veri (Poly Haven, CC0, vedi CREDITI_ASSET.md): se mancano restano quelli di prima
	var pv := Pub.mat_ph("checkered_pavement_tiles", {"uv1_scale": Vector3(3, 7.5, 1), "albedo_color": Color(1.05, 1.0, 0.95)}, Pub.CC0)
	if pv != null:
		floor_m = pv
	var mu := Pub.mat_ph("white_stucco", {"uv1_triplanar": true, "uv1_scale": Vector3(0.3, 0.3, 0.3), "albedo_color": Color(1.0, 0.92, 0.78)}, Pub.CC0)
	if mu != null:
		wall = mu
	var pi := Pub.mat_ph("marble_01", {"uv1_triplanar": true, "uv1_scale": Vector3(0.5, 0.5, 0.5), "albedo_color": Color(0.95, 0.92, 0.88)}, Pub.CC0)
	if pi != null:
		stone = pi
	# pavimento a scacchi, tappeto con la bordura d'oro, muri, zoccolo di marmo
	Forme.mi(self, Forme.plane(12, 30), floor_m, Vector3(0, 0, -6))
	Forme.mi(self, Forme.rbox(1.4, 0.016, 22, 0.006), red, Vector3(0, 0.008, -3))
	for sx in [-1.0, 1.0]:
		Forme.mi(self, Forme.box(0.03, 0.017, 22), gold, Vector3(sx * 0.66, 0.009, -3), Vector3.ZERO, Vector3.ONE, false)
	var col_prof := Forme.pts([[0.0, 0.0], [0.42, 0.0], [0.42, 0.12], [0.38, 0.16], [0.4, 0.22], [0.33, 0.3], [0.31, 1.5], [0.3, 4.5], [0.27, 6.3], [0.3, 6.36], [0.34, 6.5], [0.42, 6.7], [0.48, 6.85], [0.48, 6.95], [0.0, 6.95]])
	var col_mesh := Forme.lathe("colonna_chiesa", col_prof, 28, 0.6)
	for sx in [-1.0, 1.0]:
		Forme.mi(self, Forme.box(0.4, 9, 30), wall, Vector3(sx * 5.6, 4.5, -6))
		Forme.mi(self, Forme.rbox(0.12, 1.2, 29.6, 0.03), marble, Vector3(sx * 5.38, 0.6, -6))
		Forme.mi(self, Forme.rbox(0.18, 0.1, 29.6, 0.04), stone, Vector3(sx * 5.35, 1.25, -6))
		Forme.mi(self, Forme.rbox(0.35, 0.4, 29.6, 0.08), stone, Vector3(sx * 5.3, 7.4, -6))
		# colonne, archi sopra le finestre, finestre colorate
		for i in 4:
			var z := 3.0 - float(i) * 4.2
			Forme.mi(self, Forme.rbox(0.95, 0.25, 0.95, 0.04), stone, Vector3(sx * 4.8, 0.12, z))
			Forme.mi(self, col_mesh, stone, Vector3(sx * 4.8, 0.24, z))
			Forme.mi(self, Forme.rbox(1.0, 0.18, 1.0, 0.04), stone, Vector3(sx * 4.8, 7.25, z))
			_vetrata(Vector3(sx * 5.38, 4.6, z - 2.1), sx, i)
			var arch := []
			for k in 13:
				var a := PI * float(k) / 12.0
				arch.append(Vector3(sx * 5.36, 5.9 + sin(a) * 0.7, z - 2.1 + cos(a) * 0.7))
			arch.push_front(Vector3(sx * 5.36, 3.2, z - 2.1 + 0.7))
			arch.push_back(Vector3(sx * 5.36, 3.2, z - 2.1 - 0.7))
			Forme.mi(self, Forme.tube("arco_finestra_%d_%d" % [i, int(sx)], arch, 0.09, 8), stone)
			Forme.mi(self, Forme.rbox(0.3, 0.12, 1.7, 0.04), stone, Vector3(sx * 5.32, 3.15, z - 2.1))
	# soffitto a cassettoni: travi di legno
	Forme.mi(self, Forme.box(12, 0.4, 30), wall, Vector3(0, 9.2, -6))
	for i in 15:
		Forme.mi(self, Forme.rbox(11.0, 0.35, 0.3, 0.05), beam, Vector3(0, 8.85, 7.5 - float(i) * 2.1))
	for xx in [-3.6, -1.2, 1.2, 3.6]:
		Forme.mi(self, Forme.rbox(0.25, 0.25, 29.6, 0.05), beam, Vector3(xx, 8.9, -6))
	# controfacciata (dietro di te) con il portone
	Forme.mi(self, Forme.box(12, 9, 0.4), wall, Vector3(0, 4.5, 8.8))
	# abside: grande arco con la volta stellata, gradini, altare, croce
	Forme.mi(self, Forme.box(12, 9, 0.4), wall, Vector3(0, 4.5, -13.5))
	Forme.mi(self, Forme.quad(6.6, 5.5), stars, Vector3(0, 5.6, -13.28), Vector3.ZERO, Vector3.ONE, false)
	var big_arch := []
	for k in 25:
		var a := PI * float(k) / 24.0
		big_arch.append(Vector3(cos(a) * 3.4, 5.6 + sin(a) * 2.9, -13.2))
	big_arch.push_front(Vector3(3.4, 0.3, -13.2))
	big_arch.push_back(Vector3(-3.4, 0.3, -13.2))
	Forme.mi(self, Forme.tube("arco_abside", big_arch, 0.28, 12), stone)
	Forme.mi(self, Forme.tube("arco_abside_oro", big_arch.map(func(v): return v + Vector3(0, 0, 0.2)), 0.06, 8), gold)
	for k in 3:
		Forme.mi(self, Forme.rbox(10.0 - float(k) * 0.6, 0.15, 4.6 - float(k) * 0.5, 0.04), marble if k == 0 else stone, Vector3(0, 0.075 + float(k) * 0.15, -11.2 - float(k) * 0.25))
	# altare: marmo con il paliotto dorato e la tovaglia di pizzo
	Forme.mi(self, Forme.rbox(2.6, 1.0, 1.0, 0.04), marble, Vector3(0, 0.95, -11.4))
	Forme.mi(self, Forme.rbox(1.8, 0.6, 0.02, 0.01), gold, Vector3(0, 0.95, -10.89))
	Forme.mi(self, Forme.rbox(2.8, 0.04, 1.12, 0.015), white, Vector3(0, 1.47, -11.4))
	Forme.mi(self, Forme.box(2.8, 0.25, 0.01), white, Vector3(0, 1.36, -10.84), Vector3.ZERO, Vector3.ONE, false)
	# croce con l'aureola
	var cross := Node3D.new()
	cross.position = Vector3(0, 4.6, -13.1)
	add_child(cross)
	var dark_wood := Forme.mat("croce_legno", "noce", {"uv1_triplanar": true, "uv1_scale": Vector3(2, 2, 2), "albedo_color": Color(0.55, 0.4, 0.3)})
	Forme.mi(cross, Forme.rbox(0.16, 2.6, 0.1, 0.02), dark_wood, Vector3.ZERO)
	Forme.mi(cross, Forme.rbox(1.4, 0.16, 0.1, 0.02), dark_wood, Vector3(0, 0.6, 0))
	var halo := TorusMesh.new()
	halo.inner_radius = 0.5
	halo.outer_radius = 0.56
	halo.rings = 48
	Forme.mi(cross, halo, gold, Vector3(0, 0.6, -0.04), Vector3(90, 0, 0))
	for k in 12:
		var a := TAU * float(k) / 12.0
		Forme.mi(cross, Forme.box(0.03, 0.3, 0.02), gold, Vector3(cos(a) * 0.72, 0.6 + sin(a) * 0.72, -0.05), Vector3(0, 0, rad_to_deg(a) + 90.0), Vector3.ONE, false)
	# panche: la tua fila (z = 0) e quella davanti (z = -1.2), le altre dietro e avanti
	for row in 6:
		var z := 1.2 - float(row) * 1.2
		for sx in [-1.0, 1.0]:
			_pew(Vector3(sx * 2.25, 0, z), wood)
	# candelabri
	for p in [Vector3(-1.7, 0, -6.6), Vector3(1.7, 0, -6.6), Vector3(-1.2, 0.45, -10.9), Vector3(1.2, 0.45, -10.9)]:
		_candle(p, gold)
	# lampadari appesi
	for z in [-2.0, -7.0]:
		var ch := Node3D.new()
		ch.position = Vector3(0, 6.2, z)
		add_child(ch)
		Forme.mi(ch, Forme.cyl(0.01, 0.01, 2.6, 6), gold, Vector3(0, 1.3, 0))
		var ring := TorusMesh.new()
		ring.inner_radius = 0.55
		ring.outer_radius = 0.6
		ring.rings = 48
		Forme.mi(ch, ring, gold)
		var bulb := Forme.mat("lampadina_calda", "", {"albedo_color": Color(1, 0.9, 0.7), "emission_enabled": true, "emission": Color(1, 0.75, 0.4), "emission_energy_multiplier": 3.0})
		for k in 8:
			var a := TAU * float(k) / 8.0
			Forme.mi(ch, Forme.cyl(0.02, 0.02, 0.12, 8), white, Vector3(cos(a) * 0.58, 0.08, sin(a) * 0.58))
			Forme.mi(ch, Forme.sphere(0.025, 8), bulb, Vector3(cos(a) * 0.58, 0.17, sin(a) * 0.58), Vector3.ZERO, Vector3(1, 1.6, 1), false)
		var cl := OmniLight3D.new()
		Forme.put(cl, {"light_color": Color(1.0, 0.75, 0.45), "light_energy": 1.2, "omni_range": 7.0, "shadow_enabled": false})
		ch.add_child(cl)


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
	vec3 c = r < 0.25 ? vec3(0.9, 0.15, 0.12) : (r < 0.5 ? vec3(0.15, 0.3, 0.95) : (r < 0.75 ? vec3(0.98, 0.78, 0.2) : vec3(0.2, 0.7, 0.35)));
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
	sp.transform = Transform3D.IDENTITY.looking_at(Vector3(-side * 4.3, -5.2, 1.2), Vector3.UP).translated(pos + Vector3(-side * 0.2, 0.6, 0))
	Forme.put(sp, {"light_color": Color(1.0, 0.85, 0.6), "light_energy": 2.5, "spot_range": 10.0, "spot_angle": 16.0,
		"shadow_enabled": false, "light_volumetric_fog_energy": 2.5})
	add_child(sp)


func _pew(p: Vector3, wood: Material) -> void:
	Forme.mi(self, Forme.rbox(2.7, 0.07, 0.44, 0.025), wood, p + Vector3(0, 0.46, 0))
	Forme.mi(self, Forme.rbox(2.7, 0.55, 0.05, 0.02), wood, p + Vector3(0, 0.78, 0.22), Vector3(-8, 0, 0))
	Forme.mi(self, Forme.rbox(2.72, 0.05, 0.14, 0.02), wood, p + Vector3(0, 1.06, 0.25))
	Forme.mi(self, Forme.rbox(2.7, 0.04, 0.2, 0.015), wood, p + Vector3(0, 0.9, -0.48), Vector3(14, 0, 0))
	for sx in [-1.0, 1.0]:
		# fianchi scolpiti con il ricciolo in cima
		Forme.mi(self, Forme.rbox(0.07, 1.0, 0.66, 0.025), wood, p + Vector3(sx * 1.37, 0.5, 0.0))
		Forme.mi(self, Forme.rbox(0.08, 0.06, 0.5, 0.025), wood, p + Vector3(sx * 1.37, 0.18, 0.0))
		var scroll := TorusMesh.new()
		scroll.inner_radius = 0.05
		scroll.outer_radius = 0.1
		Forme.mi(self, scroll, wood, p + Vector3(sx * 1.37, 1.0, -0.22), Vector3(0, 0, 90))
	# inginocchiatoio imbottito
	var pad := Forme.mat("imbottitura_panca", "velluto", {"albedo_color": Color(0.35, 0.06, 0.08), "uv1_scale": Vector3(4, 1, 1)})
	Forme.mi(self, Forme.rbox(2.6, 0.09, 0.17, 0.035), pad, p + Vector3(0, 0.17, -0.5))


func _candle(p: Vector3, gold: Material) -> void:
	var prof := Forme.pts([[0.0, 0.0], [0.2, 0.0], [0.2, 0.03], [0.12, 0.08], [0.06, 0.16], [0.045, 0.3], [0.07, 0.36], [0.04, 0.42], [0.03, 0.9], [0.055, 0.95], [0.03, 1.0],
		[0.03, 1.32], [0.06, 1.36], [0.12, 1.42], [0.13, 1.45], [0.05, 1.45], [0.0, 1.45]])
	Forme.mi(self, Forme.lathe("candelabro", prof, 24), gold, p)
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
	var wood := Forme.mat("bara", "noce", {"uv1_triplanar": true, "uv1_scale": Vector3(1.4, 1.4, 1.4), "roughness": 0.22, "clearcoat_enabled": true, "clearcoat": 1.0, "clearcoat_roughness": 0.05})
	var gold := Forme.mat("oro_chiesa", "", {})
	var cloth := Forme.mat("drappo", "velluto", {"albedo_color": Color(0.2, 0.05, 0.25), "uv1_scale": Vector3(3, 3, 3)})
	var stand := Node3D.new()
	add_child(stand)
	stand.position = Vector3(0, 0, -6.4)
	# catafalco col drappo viola e la frangia d'oro
	Forme.mi(stand, Forme.rbox(0.9, 0.6, 2.1, 0.04), cloth, Vector3(0, 0.3, 0))
	Forme.mi(stand, Forme.rbox(0.94, 0.05, 2.14, 0.02), gold, Vector3(0, 0.58, 0))
	coffin = Node3D.new()
	coffin.position = Vector3(0, 0.62, 0)
	stand.add_child(coffin)
	# bara a sei lati, smussata: base, cassa, coperchio a gradini
	var outline := [Vector2(-0.22, 1.05), Vector2(0.22, 1.05), Vector2(0.36, 0.55), Vector2(0.26, -1.05), Vector2(-0.26, -1.05), Vector2(-0.36, 0.55)]
	var levels := [[0.0, 1.04], [0.05, 1.04], [0.06, 1.0], [0.42, 1.0], [0.44, 1.05], [0.48, 1.05], [0.5, 0.97], [0.58, 0.9], [0.6, 0.86], [0.6, 0.0]]
	var secs := []
	for lv in levels:
		var ring := PackedVector3Array()
		for k in 6:
			var o: Vector2 = outline[(6 - k) % 6]
			ring.append(Vector3(o.x * float(lv[1]), float(lv[0]), o.y * float(lv[1]) * (0.98 if lv[1] < 1.0 else 1.0)))
		secs.append(ring)
	Forme.mi(coffin, Forme.loft("bara_esagonale", secs, true, true, 0.5, false, false), wood)
	var hgt := 0.6
	# maniglie dorate e crocifisso sul coperchio
	for z in [-0.6, 0.0, 0.5]:
		for sx in [-1.0, 1.0]:
			var x: float = sx * (0.335 if z > 0.3 else 0.31)
			Forme.mi(coffin, Forme.rbox(0.03, 0.03, 0.24, 0.012), gold, Vector3(x + sx * 0.035, 0.26, z))
			for dz in [-0.1, 0.1]:
				Forme.mi(coffin, Forme.sphere(0.018, 8), gold, Vector3(x + sx * 0.012, 0.26, z + dz))
	Forme.mi(coffin, Forme.rbox(0.05, 0.012, 0.36, 0.005), gold, Vector3(0, hgt + 0.005, -0.55))
	Forme.mi(coffin, Forme.rbox(0.2, 0.012, 0.05, 0.005), gold, Vector3(0, hgt + 0.005, -0.65))
	# fiori sulla bara: cuscino di foglie con rose bianche e gialle
	var leaf := Forme.mat("corona", "fogliame", {"albedo_color": Color(0.7, 0.85, 0.7), "uv1_triplanar": true, "uv1_scale": Vector3(4, 4, 4)})
	var fl_w := Forme.mat("fiori_corona", "lino", {"albedo_color": Color(0.97, 0.96, 0.92), "roughness": 0.7, "subsurf_scatter_enabled": true, "subsurf_scatter_strength": 0.4})
	var fl_y := Forme.mat("fiori_gialli", "lino", {"albedo_color": Color(1.0, 0.82, 0.25), "roughness": 0.7, "subsurf_scatter_enabled": true, "subsurf_scatter_strength": 0.4})
	var rose := Forme.lathe("rosa", Forme.pts([[0.0, 0.0], [0.02, 0.005], [0.04, 0.02], [0.05, 0.04], [0.045, 0.05], [0.03, 0.035], [0.015, 0.04], [0.0, 0.03]]), 14, 0.0, 0.14, 5)
	Forme.mi(coffin, Forme.sphere(1.0, 16), leaf, Vector3(0, hgt + 0.03, 0.15), Vector3.ZERO, Vector3(0.24, 0.07, 0.5))
	for k in 22:
		var fx := rng.randf_range(-0.17, 0.17)
		var fz := rng.randf_range(-0.25, 0.55)
		Forme.mi(coffin, rose, fl_w if k % 3 else fl_y, Vector3(fx, hgt + 0.06 + 0.03 * (1.0 - absf(fx) / 0.17), fz), Vector3(rng.randf_range(-20, 20), rng.randf() * 90.0, rng.randf_range(-20, 20)), Vector3.ONE * rng.randf_range(0.9, 1.3))
	# corone di fiori sui cavalletti, con la fascia
	for sx in [-1.0, 1.0]:
		var w := Node3D.new()
		w.position = Vector3(sx * 1.05, 0, -6.0)
		w.rotation_degrees = Vector3(0, sx * -15.0, 0)
		add_child(w)
		for lx in [-0.25, 0.25]:
			Forme.mi(w, Forme.rbox(0.025, 1.4, 0.025, 0.008), gold, Vector3(lx, 0.68, 0.1 * 0.0), Vector3(-6, 0, -lx * 30.0))
		Forme.mi(w, Forme.rbox(0.025, 1.3, 0.025, 0.008), gold, Vector3(0, 0.62, -0.2), Vector3(16, 0, 0))
		var tor := TorusMesh.new()
		tor.inner_radius = 0.2
		tor.outer_radius = 0.4
		tor.rings = 32
		tor.ring_segments = 14
		Forme.mi(w, tor, leaf, Vector3(0, 1.35, 0), Vector3(80, 0, 0), Vector3(1, 0.6, 1))
		for k in 22:
			var a := TAU * float(k) / 22.0
			var rr := 0.3 + 0.05 * sin(float(k) * 2.3)
			Forme.mi(w, rose, fl_w if k % 2 else fl_y, Vector3(cos(a) * rr, 1.35 + sin(a) * rr, 0.06), Vector3(80, 0, 0), Vector3.ONE * 1.5)
		var band := Forme.mat("fascia_corona", "raso", {"albedo_color": Color(0.85, 0.85, 0.88), "cull_mode": BaseMaterial3D.CULL_DISABLED})
		Forme.mi(w, Forme.box(0.13, 0.75, 0.006), band, Vector3(0.12, 1.0, 0.1), Vector3(0, 0, 10))
		var l := Label3D.new()
		Forme.put(l, {"text": "I NIPOTI" if sx < 0 else "IL GATTO", "font_size": 26, "pixel_size": 0.003,
			"modulate": Color(0.8, 0.65, 0.2), "outline_size": 0, "shaded": true, "double_sided": false})
		l.position = Vector3(0.12, 1.0, 0.107)
		l.rotation_degrees = Vector3(0, 0, 90 + 10)
		w.add_child(l)
	# la foto dello zio Gino sul cavalletto
	var easel := Node3D.new()
	easel.position = Vector3(1.45, 0, -5.4)
	easel.rotation_degrees = Vector3(0, -25, 0)
	add_child(easel)
	var ew := Forme.mat("cavalletto", "legno", {"albedo_color": Color(0.5, 0.36, 0.22)})
	for sx in [-1.0, 1.0]:
		Forme.mi(easel, Forme.rbox(0.035, 1.5, 0.035, 0.01), ew, Vector3(sx * 0.22, 0.72, 0), Vector3(-8, 0, -sx * 6.0))
	Forme.mi(easel, Forme.rbox(0.035, 1.4, 0.035, 0.01), ew, Vector3(0, 0.66, -0.25), Vector3(14, 0, 0))
	Forme.mi(easel, Forme.rbox(0.6, 0.03, 0.06, 0.01), ew, Vector3(0, 0.95, 0.06), Vector3(-8, 0, 0))
	var frame := Forme.mat("cornice_foto", "", {"albedo_color": Color(0.85, 0.65, 0.3), "metallic": 0.9, "roughness": 0.3})
	Forme.mi(easel, Forme.rbox(0.58, 0.72, 0.035, 0.012), frame, Vector3(0, 1.32, 0.04), Vector3(-8, 0, 0))
	var photo := Forme.mat("foto_zio", "zio_gino", {"roughness": 0.25, "clearcoat_enabled": true, "clearcoat": 0.8})
	Forme.mi(easel, Forme.quad(0.48, 0.62), photo, Vector3(0, 1.32, 0.061), Vector3(-8, 0, 0), Vector3.ONE, false)
	var ribbon := Forme.mat("nastro_lutto", "raso", {"albedo_color": Color(0.03, 0.03, 0.03)})
	Forme.mi(easel, Forme.box(0.06, 0.3, 0.005), ribbon, Vector3(0.22, 1.56, 0.064), Vector3(-8, 0, 45))


# un parente seduto, visto da dietro: un personaggio vero (ragazza.gd) che si gira a guardarti
func _relative(p: Vector3, look: Dictionary, women: bool, tall: float = 1.0) -> Node3D:
	var n := Node3D.new()
	n.position = p + Vector3(0, -0.06, 0.06)
	n.rotation_degrees = Vector3(0, 180, 0)
	n.scale = Vector3.ONE * tall
	add_child(n)
	var rag := Ragazza.new()
	rag.variant = "zia" if women else "figlio"
	var lk := look.duplicate()
	lk["sudore"] = false
	rag.look = lk
	n.add_child(rag)
	rag.set_mode("grembo")
	relatives.append([rag, 0.0, n])
	return rag


func _build_people() -> void:
	var black := Color(0.06, 0.06, 0.07)
	# fila davanti (si girano a guardarti quando ridi)
	_relative(Vector3(-3.0, 0, -1.25), {"capelli": Color(0.75, 0.75, 0.78), "maglia": black, "calvo": true, "baffi": true, "cravatta": Color(0.05, 0.05, 0.05)}, false)
	_relative(Vector3(-2.1, 0, -1.3), {"capelli": Color(0.25, 0.15, 0.1), "maglia": Color(0.1, 0.07, 0.08)}, true, 0.97)
	_relative(Vector3(-0.35, 0, -1.25), {"capelli": Color(0.12, 0.08, 0.05), "maglia": black, "cravatta": Color(0.05, 0.05, 0.05)}, false, 1.03)
	_relative(Vector3(1.4, 0, -1.25), {"capelli": Color(0.1, 0.1, 0.1), "maglia": Color(0.05, 0.05, 0.06), "cappello": true, "cravatta": Color(0.05, 0.05, 0.05), "baffi": true}, false, 1.03)
	_relative(Vector3(2.4, 0, -1.3), {"capelli": Color(0.9, 0.9, 0.92), "maglia": Color(0.12, 0.1, 0.12), "velo": true}, true, 0.95)
	# la tua fila: la zia che piange (alla tua sinistra)
	aunt_head = _relative(Vector3(-2.45, 0, 0.05), {"capelli": Color(0.55, 0.3, 0.25), "maglia": Color(0.1, 0.06, 0.1), "velo": true}, true, 0.97)
	(aunt_head as Node).set("mode", "piange")
	# file piu' avanti
	_relative(Vector3(-2.6, 0, -2.45), {"capelli": Color(0.3, 0.2, 0.12), "maglia": Color(0.07, 0.07, 0.08), "cravatta": Color(0.05, 0.05, 0.05)}, false)
	_relative(Vector3(-1.5, 0, -2.5), {"capelli": Color(0.8, 0.8, 0.8), "maglia": Color(0.09, 0.08, 0.08), "velo": true}, true, 0.95)
	_relative(Vector3(2.0, 0, -2.45), {"capelli": Color(0.15, 0.1, 0.06), "maglia": Color(0.06, 0.06, 0.07), "calvo": true, "occhiali": Color(0.1, 0.1, 0.1), "cravatta": Color(0.05, 0.05, 0.05)}, false)
	_relative(Vector3(2.9, 0, -2.5), {"capelli": Color(0.2, 0.12, 0.08), "maglia": Color(0.1, 0.08, 0.09)}, true)
	_relative(Vector3(-2.2, 0, -3.65), {"capelli": Color(0.12, 0.1, 0.08), "maglia": Color(0.07, 0.07, 0.08), "cappello": true, "cravatta": Color(0.05, 0.05, 0.05)}, false)
	_relative(Vector3(1.5, 0, -3.7), {"capelli": Color(0.4, 0.25, 0.18), "maglia": Color(0.08, 0.06, 0.08), "velo": true}, true, 0.97)
	# il prete, dietro l'altare: personaggio vero col camice bianco e la stola viola
	priest = Node3D.new()
	priest.position = Vector3(0, 0.75, -12.05)
	add_child(priest)
	priest_rag = Ragazza.new()
	priest_rag.variant = "figlio"
	priest_rag.look = {"capelli": Color(0.72, 0.72, 0.74), "maglia": Color(0.95, 0.94, 0.9), "calvo": true, "occhiali": Color(0.1, 0.1, 0.1), "sudore": false}
	priest.add_child(priest_rag)
	priest_rag.set_mode("parla")
	priest_rag.talking = true
	var stole := Forme.mat("stola_viola", "raso", {"albedo_color": Color(0.38, 0.1, 0.5)})
	for sx in [-1.0, 1.0]:
		Forme.mi(priest, Forme.rbox(0.09, 0.62, 0.015, 0.006), stole, Vector3(sx * 0.07, 0.62, 0.17), Vector3(-8, 0, sx * -4.0))
	var gold_c := Forme.mat("oro_chiesa", "", {})
	Forme.mi(priest, Forme.rbox(0.03, 0.08, 0.005, 0.002), gold_c, Vector3(0.07, 0.44, 0.185), Vector3(-8, 0, 0))
	priest_arm = Node3D.new()
	priest.add_child(priest_arm)
	# libro aperto sul leggio
	var lect := Forme.mat("leggio", "legno", {"albedo_color": Color(0.6, 0.45, 0.3)})
	Forme.mi(self, Forme.rbox(0.5, 0.04, 0.36, 0.01), lect, Vector3(0.65, 1.52, -11.2), Vector3(-25, 0, 0))
	var book := Forme.mat("libro_messa", "menu", {})
	Forme.mi(self, Forme.rbox(0.42, 0.03, 0.3, 0.008), book, Vector3(0.65, 1.56, -11.2), Vector3(-25, 0, 0))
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
	qte_lim = lerpf(1.3, 1.05, diff)   # alla fine 1.05 s per premere (era 0.75: impossibile)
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
			aunt_sob = 3.0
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
		laugh += 8.0
		Forme.sfx(self, "giusto.wav", -14.0, 1.4)
	else:
		laugh += 38.0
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
			laugh += 6.0   # agitarsi a vuoto fa ridere uguale
			_laugh_check()
		return
	if k in KEYS_QTE:
		_qte_done(k == qte_key)


func _on_mom_bad(_timeout: bool) -> void:
	# il telefono in chiesa: tutti si girano
	turn = 1.0
	laugh += 15.0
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
			ev_timer = rng.randf_range(1.6, 2.6) - diff * 0.8
	laugh = maxf(0.0, laugh - delta * 1.2)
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
		var rag = r[0]
		var body: Node3D = r[2]
		# guardano l'altare; quando ridi si girano verso di te (con la faccia di chi giudica)
		var altar := Vector3(body.position.x * 0.6, 1.6, -11.0)
		rag.look_target = altar.lerp(cam.global_position if cam != null else EYE, tt)
		if rag != aunt_head:
			rag.set_mode("offesa" if tt > 0.5 else "grembo")
	# la zia: singhiozza col fazzoletto (forte, quando succede qualcosa)
	aunt_sob = maxf(0.0, aunt_sob - delta)
	aunt_head.set_mode("ride" if aunt_sob > 0.0 else "piange")      # il pianto disperato sembra una risata (peggio ancora)
	# prete che predica
	priest_rag.look_target = Vector3(sin(t * 0.3) * 3.0, 1.3, 0.0)
	priest_rag.set_mode("parla" if priest_arm.rotation.z < 0.9 else "ride")
	priest_arm.rotation.z = lerpf(priest_arm.rotation.z, 0.35 + sin(t * 1.7) * 0.25, minf(1.0, delta * 1.5))
	priest.rotation.y = sin(t * 0.4) * 0.12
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
