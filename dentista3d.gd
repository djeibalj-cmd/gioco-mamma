extends "res://livello_base.gd"
# LIVELLO 12: IL DENTISTA (prima persona, sdraiato sulla poltrona)
# Hai la bocca aperta, il trapano gira, la lampada ti acceca. E la mamma chiama.
#   W / S (o SU / GIU)   apri / chiudi la bocca: tienila nella fascia verde che vuole il dentista
#   A / D (o SX / DX)    quando il trapano prende il NERVO: stringi il bracciolo giusto, subito
#   I / O / P            rispondi alla mamma (con la bocca aperta: si capisce poco, e la bocca si chiude un po')
# Fuori dalla fascia o nervo mancato: sale il DOLORE. Pieno = svenuto. Ansia della mamma piena = game over.

const Ragazza := preload("res://ragazza.gd")
const Corpo := preload("res://corpo.gd")
const Pub := preload("res://pub_asset.gd")

const OPEN_SPEED := 0.85        # quanto si apre/chiude la bocca al secondo tenendo W/S
const DRIFT := 0.13             # la mascella stanca si chiude da sola (al secondo, cresce col tempo)
const TALK_CLOSE := 0.24        # rispondere alla mamma chiude la bocca di tanto
const PAIN_OUT := 15.0          # dolore al secondo fuori dalla fascia (moltiplicato per la distanza)
const PAIN_HEAL := 3.5          # dolore che passa al secondo quando sei nella fascia
const NERVE_PAIN := 19.0        # nervo mancato o bracciolo sbagliato

const DENTIST_LINES := [
	"Apra bene, eh. Senta solo un pizzico.",
	"Lo usa il filo interdentale? Si vede di no.",
	"Sua madre viene da me da trent'anni. Parla tanto di lei.",
	"Non deglutisca. NON deglutisca.",
	"Questo dente qui lo chiamerei... il Colosseo.",
	"Ha mangiato aglio? Lo sento da qui. Anche col trapano.",
	"Stia tranquillo, l'ho fatto un sacco di volte. Su un manichino.",
	"Mi ricorda mio figlio. Anche lui non chiama mai sua madre.",
]
const OPEN_MORE := ["Apra di più!", "Più grande! Come quando sbadiglia in chiesa!", "Spalanchi! Ho la mano dentro!"]
const OPEN_LESS := ["Non così tanto, sembra un ippopotamo.", "Chiuda un pochino. Un pochino!", "Meno! Mi vedo riflesso nelle tonsille."]


class Bocca extends Control:
	# a sinistra: la mascella (quanto e' aperta) con la fascia voluta dal dentista; al centro: il nervo
	var open := 0.5
	var band_c := 0.6
	var band_w := 0.3
	var nerve := 0                 # 0 niente, -1 sinistro (A), 1 destro (D)
	var nerve_f := 1.0             # tempo rimasto 0..1
	var flash := 0.0
	var t := 0.0
	var font_b: Font
	var font_m: Font

	func _process(delta: float) -> void:
		t += delta
		flash = maxf(0.0, flash - delta * 2.0)
		queue_redraw()

	func _draw() -> void:
		var r := Rect2(Vector2(36, 236), Vector2(96, 300))
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.07, 0.09, 0.12, 0.82)
		sb.set_corner_radius_all(18)
		sb.border_color = Color(0.55, 0.8, 0.95, 0.8).lerp(Color(1, 0.25, 0.2), flash)
		sb.set_border_width_all(3)
		draw_style_box(sb, r)
		draw_string(font_b, r.position + Vector2(0, -12), tr("BOCCA"), HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 18, Color(0.85, 0.95, 1.0))
		var inner := Rect2(r.position + Vector2(30, 18), Vector2(36, r.size.y - 36))
		draw_rect(inner, Color(0.02, 0.03, 0.04, 0.9))
		# fascia verde (in alto = bocca spalancata)
		var lo := clampf(band_c - band_w * 0.5, 0.0, 1.0)
		var hi := clampf(band_c + band_w * 0.5, 0.0, 1.0)
		var y0 := inner.end.y - inner.size.y * hi
		var y1 := inner.end.y - inner.size.y * lo
		var inside := open >= lo and open <= hi
		draw_rect(Rect2(Vector2(inner.position.x, y0), Vector2(inner.size.x, y1 - y0)), Color(0.25, 0.85, 0.4, 0.55 + 0.15 * sin(t * 6.0)))
		draw_rect(Rect2(Vector2(inner.position.x, y0), Vector2(inner.size.x, y1 - y0)), Color(0.5, 1.0, 0.6), false, 2.0)
		# il dente che indica l'apertura
		var y := inner.end.y - inner.size.y * open
		var col := Color(1, 1, 1) if inside else Color(1, 0.4, 0.3)
		var tooth := PackedVector2Array([Vector2(-17, -12), Vector2(17, -12), Vector2(15, 4), Vector2(9, 14), Vector2(4, 4), Vector2(0, 2), Vector2(-4, 4), Vector2(-9, 14), Vector2(-15, 4)])
		var tt := Transform2D(0.0, Vector2(inner.get_center().x, y))
		draw_colored_polygon(tt * tooth, col)
		draw_polyline(tt * (tooth + PackedVector2Array([tooth[0]])), Color(0.1, 0.1, 0.12), 2.0)
		draw_string(font_m, r.position + Vector2(0, r.size.y + 22), tr("W  apri"), HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 14, Color(0.85, 0.95, 1.0, 0.85))
		draw_string(font_m, r.position + Vector2(0, r.size.y + 40), tr("S  chiudi"), HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 14, Color(0.85, 0.95, 1.0, 0.85))
		# il nervo: lampo al centro con il bracciolo da stringere
		if nerve != 0:
			var c := Vector2(640, 250)
			var a := 0.75 + 0.25 * sin(t * 30.0)
			var box := Rect2(c - Vector2(250, 62), Vector2(500, 124))
			var sb2 := StyleBoxFlat.new()
			sb2.bg_color = Color(0.45, 0.02, 0.04, 0.88)
			sb2.set_corner_radius_all(20)
			sb2.border_color = Color(1, 0.85, 0.2, a)
			sb2.set_border_width_all(5)
			draw_style_box(sb2, box)
			draw_string(font_b, box.position + Vector2(0, 44), tr("NERVO!!!"), HORIZONTAL_ALIGNMENT_CENTER, box.size.x, 34, Color(1, 0.92, 0.4))
			var txt := tr("STRINGI IL BRACCIOLO SINISTRO") if nerve < 0 else tr("STRINGI IL BRACCIOLO DESTRO")
			draw_string(font_b, box.position + Vector2(0, 86), txt, HORIZONTAL_ALIGNMENT_CENTER, box.size.x, 22, Color(1, 1, 1))
			draw_rect(Rect2(box.position + Vector2(24, 104), Vector2((box.size.x - 48) * nerve_f, 7)), Color(1, 0.85, 0.2))
			# tasto VERO grande dalla parte del bracciolo (come quelli della schermata prima del livello), che pulsa
			var kx := box.position.x - 80.0 if nerve < 0 else box.end.x + 80.0
			_tasto_grande(Vector2(kx, c.y), "A" if nerve < 0 else "D", 1.0 + 0.08 * absf(sin(t * 9.0)))


	# tastino della tastiera grande: corpo chiaro con il "gradino" sotto (stesso stile di comandi.gd)
	func _tasto_grande(centro: Vector2, lettera: String, sc: float) -> void:
		var lato := 104.0 * sc
		var base := Rect2(centro - Vector2(lato, lato) * 0.5, Vector2(lato, lato))
		var sb := StyleBoxFlat.new()
		sb.set_corner_radius_all(int(16 * sc))
		sb.shadow_color = Color(0, 0, 0, 0.45)
		sb.shadow_size = 10
		sb.bg_color = Color(0.62, 0.58, 0.55)
		draw_style_box(sb, base)
		var top := Rect2(base.position, Vector2(lato, lato - 11.0 * sc))
		var sb2 := StyleBoxFlat.new()
		sb2.set_corner_radius_all(int(16 * sc))
		sb2.bg_color = Color(0.97, 0.95, 0.92)
		sb2.border_color = Color(1, 0.85, 0.2)
		sb2.set_border_width_all(4)
		draw_style_box(sb2, top)
		var fs := int(58 * sc)
		var sz := font_b.get_string_size(lettera, HORIZONTAL_ALIGNMENT_LEFT, -1, fs)
		var cc := top.get_center()
		draw_string(font_b, Vector2(cc.x - sz.x * 0.5, cc.y + fs * 0.36), lettera, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(0.16, 0.1, 0.07))


var cam: Camera3D
var ui: Bocca
var dentist                      # Ragazza (busto, testa, braccia) del dentista: e' dentro dentist_root (Corpo, in piedi)
var dentist_root: Node3D
var assistant
var assistant_root: Node3D
var drill: Node3D
var drill_tip: Node3D
var suction: Node3D
var lamp_light: SpotLight3D
var lamp_face: MeshInstance3D
var hand_l: Node3D
var hand_r: Node3D
var drill_snd: AudioStreamPlayer
var suck_snd: AudioStreamPlayer

var open := 0.55
var band_c := 0.6
var band_w := 0.32
var band_target := 0.6
var band_t := 3.0
var pain := 0.0
var drilling := true
var drill_t := 4.0
var nerve := 0
var nerve_t := 0.0
var nerve_lim := 1.0
var nerve_cool := 4.5
var squeeze := [0.0, 0.0]        # animazione delle mani che stringono i braccioli
var shake := 0.0
var line_cool := 2.5
var said_open := 0.0
var flinch := 0.0


func _init() -> void:
	level_num = 12
	level_name = "IL DENTISTA"
	level_time = 60.0
	next_scene = "res://inferno3d.tscn"
	music_file = "musica_dentista.ogg"
	music_db = -15.0
	q_slow = 5.4
	q_fast = 3.2
	gap_min = 1.5
	gap_max = 2.6
	intro_text = "Sei dal dentista. Bocca spalancata, trapano acceso.\nTieni la bocca aperta quanto vuole lui (fascia verde).\nQuando prende il NERVO, stringi il bracciolo giusto. Subito.\nE la mamma chiama. Rispondere con la bocca aperta... si fa quel che si puo'.\n\nW / S    apri / chiudi la bocca\nA / D    stringi il bracciolo (quando tocca il nervo)\nI / O / P (1 / 2 / 3)    rispondi alla mamma\n\nResisti 60 secondi."
	win_text = "Otturazione finita. Conto: 380 euro.\nLa mamma: \"Al mio dentista pagavo con le uova.\nE comunque potevi venire dal mio.\""
	ansia_lose_text = "La mamma ha chiamato lo studio.\nOra e' in sala d'attesa.\nHa portato le polpette per il dentista."
	mom_questions = [
		{"q": "Sei dal dentista? Chiedigli se fa lo sconto alla zia.", "a": ["Glielo chiedo, mamma", "Mamma, ho le mani di uno in bocca", "La zia ha la dentiera"], "good": 0},
		{"q": "Perché parli così? Sei ubriaco alle dieci di mattina?", "a": ["Ho la bocca aperta, mamma", "Un pochino", "Sono dal dentista, te l'ho detto tre volte"], "good": 0},
		{"q": "Te l'avevo detto di non mangiare le caramelle!", "a": ["Avevi ragione, mamma", "Erano le tue, del cassetto", "Ho trent'anni"], "good": 0},
		{"q": "Ti fa male? Se ti fa male digli che conosci tua madre.", "a": ["Non fa male, mamma", "Lo sa già. Mi sta trapanando di più.", "Fa malissimo"], "good": 0},
		{"q": "È bravo almeno? Ha la laurea appesa al muro?", "a": ["Sì, incorniciata", "C'è appeso un calendario", "Si è laureato su internet"], "good": 0},
		{"q": "Dopo vieni a pranzo? Ho fatto il torrone.", "a": ["Vengo, ma il torrone no", "Mamma, mi stanno curando i denti", "Il torrone mi ha portato qui"], "good": 0},
		{"q": "Ti ha messo il bavaglino? Non sporcare la camicia buona.", "a": ["Sì, ce l'ho", "Ho la camicia di ieri", "Il bavaglino è già rosso"], "good": 0},
		{"q": "La zia dice che il suo dentista l'ha fatta piangere. Tu piangi?", "a": ["No, sono forte", "Un po'", "Piange il dentista"], "good": 0},
	]


# ------------------------------------------------------------ scena

func _build_level() -> void:
	make_env({"ambient_light_energy": 0.36, "tonemap_exposure": 1.0, "adjustment_contrast": 1.1, "glow_intensity": 0.8, "glow_bloom": 0.08, "glow_hdr_threshold": 1.1,
		"fog_enabled": false}, {
		"sky_top_color": Color(0.85, 0.9, 0.95), "sky_horizon_color": Color(0.95, 0.95, 0.95),
		"ground_bottom_color": Color(0.8, 0.82, 0.85), "ground_horizon_color": Color(0.9, 0.9, 0.92), "sky_energy_multiplier": 0.7})
	_build_room()
	_build_chair()
	_build_lamp()
	_build_people()
	_build_tools()
	cam = make_camera(68.0, 40.0)
	cam.position = Vector3(0, 1.02, 0.05)
	cam.rotation_degrees = Vector3(26, 0, 0)
	add_child(cam)


func _build_room() -> void:
	var wall := Forme.mat("muro_dentista", "intonaco", {"albedo_color": Color(0.72, 0.88, 0.98), "uv1_triplanar": true, "uv1_scale": Vector3(0.5, 0.5, 0.5)})
	var ceil_m := Forme.mat("controsoffitto_dentista", "controsoffitto", {"uv1_triplanar": true, "uv1_scale": Vector3(0.5, 0.5, 0.5), "albedo_color": Color(0.96, 0.96, 0.95)})
	var floor_m := Forme.mat("pavimento_dentista", "gres", {"uv1_triplanar": true, "uv1_scale": Vector3(0.6, 0.6, 0.6), "albedo_color": Color(0.85, 0.87, 0.9)})
	var white := Forme.mat("bianco_lucido", "", {"albedo_color": Color(0.95, 0.96, 0.97), "roughness": 0.18, "clearcoat_enabled": true})
	Forme.mi(self, Forme.box(7.0, 0.1, 8.0), floor_m, Vector3(0, -0.05, -1.5))
	Forme.mi(self, Forme.box(7.0, 0.1, 8.0), ceil_m, Vector3(0, 2.75, -1.5))
	Forme.mi(self, Forme.box(7.0, 2.8, 0.1), wall, Vector3(0, 1.4, -4.2))
	Forme.mi(self, Forme.box(0.1, 2.8, 8.0), wall, Vector3(-2.6, 1.4, -1.5))
	Forme.mi(self, Forme.box(0.1, 2.8, 8.0), wall, Vector3(2.6, 1.4, -1.5))
	Forme.mi(self, Forme.box(7.0, 2.8, 0.1), wall, Vector3(0, 1.4, 2.2))
	# plafoniere quadrate nel controsoffitto
	var panel := Forme.mat("plafoniera", "", {"albedo_color": Color(1, 1, 1), "emission_enabled": true, "emission": Color(1.0, 0.98, 0.94), "emission_energy_multiplier": 1.4})
	for p in [Vector3(-1.2, 2.69, -1.6), Vector3(1.2, 2.69, -1.6), Vector3(0, 2.69, -3.0)]:
		Forme.mi(self, Forme.box(0.6, 0.02, 0.6), panel, p, Vector3.ZERO, Vector3.ONE, false)
	var amb := OmniLight3D.new()
	amb.position = Vector3(0, 2.4, -1.6)
	Forme.put(amb, {"light_color": Color(0.95, 0.98, 1.0), "light_energy": 0.9, "omni_range": 6.0, "shadow_enabled": QUALITY >= 1, "shadow_blur": 1.5, "light_size": 0.4})
	add_child(amb)
	# il poster sul soffitto (per chi sta sdraiato): "SORRIDI!"
	var poster := Forme.mat("poster_dentista", "", {"albedo_color": Color(0.35, 0.75, 0.95), "roughness": 0.6})
	Forme.mi(self, Forme.box(1.3, 0.01, 0.85), poster, Vector3(0.0, 2.69, -2.1), Vector3.ZERO, Vector3.ONE, false)
	var pl := Label3D.new()
	Forme.put(pl, {"text": "SORRIDI!\n(TANTO PAGHI TU)", "font_size": 64, "pixel_size": 0.0042, "modulate": Color(1, 1, 1), "outline_size": 10, "outline_modulate": Color(0.05, 0.25, 0.45)})
	pl.position = Vector3(0.0, 2.675, -2.1)
	pl.rotation_degrees = Vector3(90, 0, 0)
	add_child(pl)
	# un grande dente sorridente disegnato sul poster
	var tooth_m := Forme.mat("dente_poster", "", {"albedo_color": Color(1, 1, 1), "roughness": 0.3})
	var tp := Forme.pts([[0.0, 0.0], [0.07, 0.0], [0.11, 0.05], [0.12, 0.13], [0.1, 0.2], [0.0, 0.22]])
	Forme.mi(self, Forme.lathe("dente_poster", tp, 16), tooth_m, Vector3(0.48, 2.66, -2.1), Vector3(180, 0, 0), Vector3(1, 0.4, 1), false)
	# finestra con le tapparelle a destra, attestati appesi a sinistra
	var glass := Forme.mat("vetro_finestra_dentista", "", {"albedo_color": Color(0.75, 0.88, 1.0), "emission_enabled": true, "emission": Color(0.75, 0.88, 1.0), "emission_energy_multiplier": 0.9})
	Forme.mi(self, Forme.box(0.02, 1.0, 1.3), glass, Vector3(2.54, 1.7, -2.0), Vector3.ZERO, Vector3.ONE, false)
	var slat := Forme.mat("lamelle_dentista", "lamella", {"albedo_color": Color(0.92, 0.92, 0.9)})
	for k in 12:
		Forme.mi(self, Forme.box(0.03, 0.06, 1.34), slat, Vector3(2.5, 2.15 - float(k) * 0.085, -2.0), Vector3(0, 0, 35), Vector3.ONE, false)
	var frame := Forme.mat("cornice_attestato", "", {"albedo_color": Color(0.15, 0.12, 0.1), "roughness": 0.4})
	var cert := Forme.mat("attestato_dentista", "attestato", {})
	for k in 2:
		var p := Vector3(-2.53, 1.75, -1.3 - float(k) * 0.9)
		Forme.mi(self, Forme.box(0.03, 0.5, 0.66), frame, p)
		Forme.mi(self, Forme.box(0.01, 0.42, 0.58), cert, p + Vector3(0.02, 0, 0), Vector3.ZERO, Vector3.ONE, false)
	var dip := Label3D.new()
	Forme.put(dip, {"text": "LAUREA IN ODONTOIATRIA\nUNIVERSITA' DI INTERNET", "font_size": 22, "pixel_size": 0.0022, "modulate": Color(0.25, 0.15, 0.1), "outline_size": 0, "shaded": true})
	dip.position = Vector3(-2.5, 1.62, -1.3)
	dip.rotation_degrees = Vector3(0, 90, 0)
	add_child(dip)
	# la TV appesa in alto: dentro, il canale del dentista
	var tv := Forme.mat("tv_dentista", "", {"albedo_color": Color(0.05, 0.05, 0.06), "roughness": 0.3})
	Forme.mi(self, Forme.rbox(0.9, 0.55, 0.06, 0.02), tv, Vector3(-1.4, 2.35, -2.6), Vector3(-30, 30, 0))
	var screen := Forme.mat("schermo_tv_dentista", "", {"albedo_color": Color(0.2, 0.5, 0.7), "emission_enabled": true, "emission": Color(0.35, 0.7, 0.95), "emission_energy_multiplier": 1.2})
	Forme.mi(self, Forme.box(0.82, 0.47, 0.01), screen, Vector3(-1.39, 2.355, -2.565), Vector3(-30, 30, 0), Vector3.ONE, false)
	var tl := Label3D.new()
	Forme.put(tl, {"text": "LO SAPEVI?\nIL 9 DENTISTI SU 10\nRACCOMANDA LA MAMMA", "font_size": 30, "pixel_size": 0.0025, "modulate": Color(1, 1, 1), "outline_size": 6, "outline_modulate": Color(0, 0.1, 0.2)})
	tl.position = Vector3(-1.38, 2.36, -2.55)
	tl.rotation_degrees = Vector3(-30, 30, 0)
	add_child(tl)
	# mobiletto bianco con lavandino in fondo
	Forme.mi(self, Forme.rbox(1.8, 0.9, 0.55, 0.03), white, Vector3(0.6, 0.45, -3.85))
	Forme.mi(self, Forme.rbox(1.85, 0.04, 0.6, 0.01), _piano_marmo(), Vector3(0.6, 0.92, -3.85))


func _build_chair() -> void:
	# la poltrona: vedi le tue ginocchia, le scarpe in fondo e i due braccioli
	var green := Forme.mat("similpelle_poltrona", "gomma", {"albedo_color": Color(0.22, 0.62, 0.62), "roughness": 0.35, "clearcoat_enabled": true, "clearcoat": 0.4, "uv1_triplanar": true})
	var jeans := Forme.mat("jeans_paziente", "jeans", {"uv1_triplanar": true, "uv1_scale": Vector3(2, 2, 2)})
	var shoe := Forme.mat("scarpe", "", {"albedo_color": Color(0.03, 0.03, 0.03), "roughness": 0.3, "clearcoat_enabled": true, "clearcoat": 0.5})
	var bib := Forme.mat("bavaglino", "", {"albedo_color": Color(0.55, 0.8, 0.98), "roughness": 0.8})
	Forme.mi(self, Forme.rbox(0.62, 0.14, 1.4, 0.06), green, Vector3(0, 0.55, -0.9), Vector3(-8, 0, 0))
	for sx in [-1.0, 1.0]:
		# gambe sotto i jeans, ginocchia un po' piegate
		Forme.mi(self, Forme.capsule(0.075, 0.58), jeans, Vector3(sx * 0.12, 0.78, -0.75), Vector3(-75, 0, 0))
		Forme.mi(self, Forme.capsule(0.065, 0.55), jeans, Vector3(sx * 0.12, 0.72, -1.25), Vector3(-108, 0, 0))
		Forme.mi(self, Forme.rbox(0.11, 0.1, 0.27, 0.04), shoe, Vector3(sx * 0.12, 0.66, -1.58), Vector3(-15, 0, 0))
		# braccioli
		Forme.mi(self, Forme.rbox(0.1, 0.08, 0.55, 0.035), green, Vector3(sx * 0.36, 0.78, -0.3), Vector3(-6, 0, 0))
	# il bavaglino di carta sul petto (si vede in basso)
	Forme.mi(self, Forme.rbox(0.42, 0.01, 0.34, 0.005), bib, Vector3(0, 0.88, -0.32), Vector3(-30, 0, 0))
	var chain := Forme.mat("catenella", "", {"albedo_color": Color(0.8, 0.8, 0.82), "metallic": 1.0, "roughness": 0.25})
	for sx in [-1.0, 1.0]:
		Forme.mi(self, Forme.cyl(0.004, 0.004, 0.22, 6), chain, Vector3(sx * 0.2, 0.95, -0.17), Vector3(-30, 0, sx * 30.0))
	# le tue mani sui braccioli (stringono quando prende il nervo)
	var skin := Forme.mat("pelle_paziente", "pelle_umana", {"albedo_color": Color(0.95, 0.78, 0.68), "subsurf_scatter_enabled": true, "subsurf_scatter_strength": 0.35, "subsurf_scatter_skin_mode": true, "rim_enabled": true, "rim": 0.3, "rim_tint": 0.5})
	var sleeve := Forme.mat("felpa_paziente", "lino", {"albedo_color": Color(0.35, 0.36, 0.42)})
	hand_l = Node3D.new()
	hand_r = Node3D.new()
	for k in 2:
		var h: Node3D = hand_l if k == 0 else hand_r
		var sx := -1.0 if k == 0 else 1.0
		h.position = Vector3(sx * 0.36, 0.85, -0.42)
		add_child(h)
		Forme.mi(h, Forme.capsule(0.05, 0.42), sleeve, Vector3(0, -0.01, 0.24), Vector3(-90, 0, 0))
		Forme.mi(h, Forme.sphere(1.0, 14), skin, Vector3(0, 0, -0.03), Vector3.ZERO, Vector3(0.05, 0.03, 0.07))
		for f in 4:
			Forme.mi(h, Forme.capsule(0.012, 0.07), skin, Vector3(sx * -0.02 + (float(f) - 1.5) * 0.02 * sx * -1.0, -0.02, -0.085), Vector3(-60, 0, 0))


func _build_lamp() -> void:
	# la lampada da dentista: braccio snodato e parabola che ti acceca
	var metal := Forme.mat("metallo_lampada", "", {"albedo_color": Color(0.88, 0.89, 0.9), "metallic": 1.0, "roughness": 0.25})
	var lamp := Node3D.new()
	lamp.position = Vector3(0.15, 2.05, -0.95)
	add_child(lamp)
	Forme.mi(self, Forme.cyl(0.03, 0.03, 0.65, 12), metal, Vector3(0.15, 2.42, -1.05))
	Forme.mi(self, Forme.cyl(0.025, 0.025, 0.7, 12), metal, Vector3(0.45, 2.2, -1.0), Vector3(0, 0, 70))
	Forme.mi(lamp, Forme.rbox(0.62, 0.12, 0.3, 0.06), metal, Vector3(0, 0.06, 0), Vector3(-38, 0, 0))
	lamp_face = Forme.mi(lamp, Forme.rbox(0.52, 0.02, 0.22, 0.04), Forme.mat("luce_lampada", "", {"albedo_color": Color(1, 1, 0.95),
		"emission_enabled": true, "emission": Color(1.0, 0.97, 0.88), "emission_energy_multiplier": 6.0}), Vector3(0, -0.005, 0.03), Vector3(-38, 0, 0), Vector3.ONE, false)
	for sx in [-1.0, 1.0]:
		Forme.mi(lamp, Forme.rbox(0.06, 0.06, 0.06, 0.02), Forme.mat("maniglia_lampada", "", {"albedo_color": Color(0.2, 0.55, 0.6)}), Vector3(sx * 0.34, 0.06, 0), Vector3(-38, 0, 0))
	lamp_light = SpotLight3D.new()
	lamp_light.position = Vector3(0.15, 1.98, -0.9)
	Forme.put(lamp_light, {"light_color": Color(1.0, 0.97, 0.9), "light_energy": 6.0, "spot_range": 4.0, "spot_angle": 32.0, "shadow_enabled": QUALITY >= 1})
	add_child(lamp_light)
	lamp_light.look_at(Vector3(0, 1.0, 0.1), Vector3.UP)


func _build_people() -> void:
	# Dentista e assistente IN PIEDI, interi (gambe, piedi a terra), fermi nel loro posto ai lati della poltrona:
	# niente si sposta, quindi niente compenetrazioni. Sono chini sulla tua bocca e con le mani (guanti di lattice)
	# reggono davvero il trapano e l'aspiratore (r_hold / l_hold aggiornati a ogni fotogramma in _animate).
	var glove := Forme.mat("guanto_lattice", "", {"albedo_color": Color(0.55, 0.62, 0.95), "roughness": 0.45})
	dentist_root = _medico(Vector3(0.56, 0.0, -1.3), {"capelli": Color(0.25, 0.25, 0.27), "maglia": Color(0.45, 0.75, 0.68), "pelle": Color(0.9, 0.74, 0.64),
		"calvo": false, "baffi": false, "occhiali": Color(0.75, 0.85, 0.95), "sudore": false}, Color(0.4, 0.68, 0.62), glove)
	dentist = (dentist_root as Corpo).rag
	_mask(dentist, Color(0.5, 0.75, 0.95), Color(0.45, 0.75, 0.68))
	assistant_root = _medico(Vector3(-0.78, 0.0, -1.08), {"capelli": Color(0.55, 0.3, 0.12), "maglia": Color(0.95, 0.65, 0.75), "pelle": Color(0.78, 0.58, 0.45),
		"calvo": false, "baffi": true, "sudore": true}, Color(0.88, 0.58, 0.68), glove)
	assistant = (assistant_root as Corpo).rag
	_mask(assistant, Color(0.95, 0.7, 0.8), Color(0.95, 0.65, 0.75))


# un medico in piedi nel punto "feet", girato verso la tua bocca, chino in avanti
func _medico(feet: Vector3, look: Dictionary, trousers: Color, glove: Material) -> Node3D:
	var c := Corpo.new("figlio")
	c.look = look
	c.pantaloni = trousers
	c.position = feet
	var mouth := Vector3(0.0, 0.95, -0.03)
	c.rotation.y = atan2(mouth.x - feet.x, mouth.z - feet.z)
	add_child(c)
	var g: Ragazza = c.rag
	g.set_mode("ascolta")
	g.lean_extra = 0.42
	g.look_target = Vector3(0, 1.02, 0.05)
	# guanti di lattice al posto delle mani nude
	for side in 2:
		var hm: Dictionary = g.hand_meshes[side]
		for key in hm:
			(hm[key] as MeshInstance3D).material_override = glove
	return c


func _mask(g, col: Color, cap_col: Color) -> void:
	var h: Node3D = g.head
	if h == null:
		return
	var m := Forme.mat("mascherina_%s" % col.to_html(false), "lino", {"albedo_color": col, "roughness": 0.85})
	Forme.mi(h, Forme.sphere(1.0, 18), m, Vector3(0, -0.045, 0.065), Vector3(10, 0, 0), Vector3(0.078, 0.052, 0.045))
	Forme.mi(h, Forme.sphere(1.0, 18), Forme.mat("cuffietta_%s" % cap_col.to_html(false), "lino", {"albedo_color": cap_col, "roughness": 0.9}),
		Vector3(0, 0.075, -0.01), Vector3.ZERO, Vector3(0.105, 0.075, 0.11))


func _build_tools() -> void:
	# il trapano (manipolo) che entra dal basso a destra, verso la tua bocca
	var steel := Forme.mat("acciaio_trapano", "", {"albedo_color": Color(0.82, 0.84, 0.86), "metallic": 1.0, "roughness": 0.2})
	drill = Node3D.new()
	add_child(drill)
	Forme.mi(drill, Forme.cyl(0.014, 0.018, 0.22, 14), steel, Vector3(0, 0, 0.11), Vector3(90, 0, 0))
	Forme.mi(drill, Forme.cyl(0.012, 0.012, 0.05, 12), steel, Vector3(0, -0.02, -0.01), Vector3(0, 0, 0))
	drill_tip = Forme.mi(drill, Forme.cyl(0.0015, 0.002, 0.03, 6), steel, Vector3(0, -0.05, -0.01))
	Forme.mi(drill, Forme.tube("cavo_trapano", [Vector3(0, 0, 0.22), Vector3(0.05, -0.05, 0.4), Vector3(0.15, -0.3, 0.55)], 0.008, 6), Forme.mat("tubo_grigio", "", {"albedo_color": Color(0.3, 0.3, 0.32)}))
	# l'aspiratore (cannuccia) da sinistra
	suction = Node3D.new()
	add_child(suction)
	var white := Forme.mat("aspiratore", "", {"albedo_color": Color(0.95, 0.95, 0.96), "roughness": 0.3})
	Forme.mi(suction, Forme.tube("cannula", [Vector3(0, 0, 0), Vector3(-0.03, -0.01, 0.12), Vector3(-0.12, -0.06, 0.3)], 0.011, 8), white)
	# il carrello degli attrezzi a destra, dietro al dentista: vassoio su una colonna con la base a ruote (poggia a terra)
	var tray := Forme.mat("vassoio_attrezzi", "", {"albedo_color": Color(0.85, 0.86, 0.88), "metallic": 0.8, "roughness": 0.25})
	var cart := Vector3(1.25, 0.0, -0.45)
	Forme.mi(self, Forme.rbox(0.5, 0.02, 0.32, 0.01), tray, cart + Vector3(0, 1.0, 0), Vector3(0, -20, 0))
	Forme.mi(self, Forme.cyl(0.022, 0.022, 0.98, 10), steel, cart + Vector3(0, 0.5, 0))
	for k in 5:
		var a := float(k) / 5.0 * TAU
		Forme.mi(self, Forme.box(0.26, 0.025, 0.03), steel, cart + Vector3(cos(a) * 0.13, 0.04, sin(a) * 0.13), Vector3(0, -rad_to_deg(a), 0))
		Forme.mi(self, Forme.sphere(0.025, 8), Forme.mat("ruota_carrello", "", {"albedo_color": Color(0.1, 0.1, 0.11), "roughness": 0.5}), cart + Vector3(cos(a) * 0.25, 0.025, sin(a) * 0.25))
	for k in 5:
		Forme.mi(self, Forme.cyl(0.004, 0.004, 0.18, 6), steel, cart + Vector3(-0.14 + float(k) * 0.07, 1.02, 0), Vector3(90, -20, 0))


func _piano_marmo() -> Material:
	# marmo bianco vero (ambientCG, CC0, vedi CREDITI_ASSET.md): se manca resta quello di prima
	var m := Pub.mat_acg("Marble021", {"uv1_triplanar": true, "roughness": 0.2, "roughness_texture": null, "clearcoat_enabled": true}, Pub.CC0)
	if m != null:
		return m
	return Forme.mat("piano_marmo", "marmo", {"uv1_triplanar": true})


func _after_hud() -> void:
	hud.show_meter("DOLORE", Color(1.0, 0.35, 0.3))
	hud.set_meter(0.0)
	var lay := CanvasLayer.new()
	lay.layer = 4
	add_child(lay)
	ui = Bocca.new()
	ui.size = Vector2(1280, 720)
	ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.font_b = load("res://assets/font/Poppins-Bold.ttf")
	ui.font_m = load("res://assets/font/Poppins-Medium.ttf")
	lay.add_child(ui)
	drill_snd = Forme.player(self, "trapano.ogg", -15.0, true)
	suck_snd = Forme.player(self, "aspiratore.ogg", -22.0, true)


func _on_start() -> void:
	drill_snd.play()
	suck_snd.play()


# ------------------------------------------------------------ gioco

func _update_level(delta: float, diff: float) -> void:
	# --- la mascella: W apre, S chiude, da sola si chiude (sempre di piu')
	var dir := 0.0
	if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
		dir += 1.0
	if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
		dir -= 1.0
	if Pad.stick().y != 0.0:
		dir = -Pad.stick().y
	open += (dir * OPEN_SPEED - (DRIFT + 0.12 * diff) * (1.0 if dir <= 0.0 else 0.4)) * delta
	# il dentista spinge, il corpo trema: piccoli sobbalzi casuali
	open += sin(t * 7.3) * sin(t * 3.1) * 0.05 * delta * (1.0 + 2.0 * diff)
	open = clampf(open, 0.0, 1.0)
	# --- la fascia voluta dal dentista si sposta
	band_t -= delta
	if band_t <= 0.0:
		var old := band_target
		band_target = clampf(rng.randf_range(0.25, 0.88), 0.25, 0.88)
		if absf(band_target - old) < 0.2:
			band_target = 0.88 if old < 0.55 else 0.3
		band_t = rng.randf_range(3.4, 5.4) - 1.6 * diff
		if band_target > old:
			hud.say("Dentista", OPEN_MORE[rng.randi() % OPEN_MORE.size()], Color(0.7, 0.95, 0.9))
		else:
			hud.say("Dentista", OPEN_LESS[rng.randi() % OPEN_LESS.size()], Color(0.7, 0.95, 0.9))
		dentist.talking = true
		get_tree().create_timer(1.2, false).timeout.connect(func(): dentist.talking = false)
	band_c = move_toward(band_c, band_target, delta * (0.35 + 0.35 * diff))
	band_w = lerpf(0.32, 0.17, diff)
	var lo := band_c - band_w * 0.5
	var hi := band_c + band_w * 0.5
	var out := 0.0
	if open < lo:
		out = lo - open
	elif open > hi:
		out = open - hi
	var drill_k := 1.0 if drilling else 0.35
	if out > 0.0:
		pain += PAIN_OUT * (0.6 + out * 4.0) * drill_k * delta
		ui.flash = minf(1.0, ui.flash + delta * 3.0)
	else:
		pain = maxf(0.0, pain - PAIN_HEAL * delta)
	# --- il trapano: lavora, si ferma (aspira, sciacqua), riparte
	drill_t -= delta
	if drill_t <= 0.0:
		drilling = not drilling
		drill_t = rng.randf_range(3.5, 6.0) if drilling else rng.randf_range(1.2, 2.0) - 0.5 * diff
		if not drilling:
			hud.say("Dentista", ["Aspiriamo un attimo.", "Sciacqui. No, non ancora.", "Vediamo... mmh. Mmmh. MMMH."][rng.randi() % 3], Color(0.7, 0.95, 0.9))
	# --- il nervo
	if nerve == 0:
		nerve_cool -= delta * (1.0 if drilling else 0.3)
		if nerve_cool <= 0.0:
			nerve = -1 if rng.randf() < 0.5 else 1
			nerve_lim = lerpf(1.6, 1.1, diff)   # tempo per stringere (era 1.25 -> 0.62: troppo veloce)
			nerve_t = nerve_lim
			Forme.sfx(self, "nervo.wav", -4.0)
			shake = 0.5
	else:
		nerve_t -= delta
		if nerve_t <= 0.0:
			_nerve_fail("Troppo tardi!")
	ui.nerve = nerve
	ui.nerve_f = clampf(nerve_t / nerve_lim, 0.0, 1.0) if nerve != 0 else 0.0
	ui.open = open
	ui.band_c = band_c
	ui.band_w = band_w
	# --- battute del dentista ogni tanto
	line_cool -= delta
	if line_cool <= 0.0 and nerve == 0:
		line_cool = rng.randf_range(6.0, 9.0)
		hud.say("Dentista", DENTIST_LINES[rng.randi() % DENTIST_LINES.size()], Color(0.7, 0.95, 0.9))
		dentist.talking = true
		get_tree().create_timer(2.0, false).timeout.connect(func(): dentist.talking = false)
	hud.set_meter(pain)
	hud.set_stress(maxf(ansia / 100.0, clampf((pain - 50.0) / 50.0, 0.0, 1.0)))
	if pain >= 100.0:
		_finish(false, "Sei svenuto sulla poltrona.\nTi sei svegliato con due denti in meno\ne la mamma in sala d'attesa che litiga con la segretaria.")


func _nerve_fail(msg: String) -> void:
	nerve = 0
	nerve_cool = rng.randf_range(4.0, 6.2)
	pain += NERVE_PAIN
	open = clampf(open - 0.32, 0.0, 1.0)       # sobbalzi e chiudi la bocca di colpo
	flinch = 0.6
	shake = 1.0
	Forme.sfx(self, "ahia.wav", -3.0)
	hud.notice(msg + "  AHIA!")
	hud.say("Dentista", ["FERMO! Ho quasi trapanato la lingua!", "Non mi morda! NON MI MORDA!", "Se si muove ancora la addormento. Con la sedia."][rng.randi() % 3], Color(1.0, 0.6, 0.5))


func _level_key(k: int) -> void:
	if nerve == 0:
		return
	var side := 0
	if k == KEY_A or k == KEY_LEFT:
		side = -1
	elif k == KEY_D or k == KEY_RIGHT:
		side = 1
	if side == 0:
		return
	squeeze[0 if side < 0 else 1] = 1.0
	if side == nerve:
		nerve = 0
		nerve_cool = rng.randf_range(4.2, 6.8)
		pain = maxf(0.0, pain - 4.0)
		Forme.sfx(self, "scricchiolio.wav", -6.0)
		hud.notice("Stretto! Il bracciolo ringrazia.")
	else:
		_nerve_fail("Bracciolo sbagliato!")


# parlare con la bocca aperta: la risposta esce storpiata e la bocca si chiude un po'
func _answer(slot: int) -> void:
	if not waiting:
		return
	var txt := str(cur_q["a"][order[slot]])
	super._answer(slot)
	open = clampf(open - TALK_CLOSE, 0.0, 1.0)
	hud.say("Tu", _garble(tr(txt)), Color(0.85, 0.9, 1.0))


static func _garble(s: String) -> String:
	# "Si' mamma" -> "Hi' hahha": le consonanti diventano h/g/a, le vocali restano
	var out := ""
	var cons := "bcdfgjklmnpqrstvwxyzBCDFGJKLMNPQRSTVWXYZ"
	var i := 0
	for ch in s:
		if cons.contains(ch):
			out += ["h", "g", "hh", "a"][i % 4]
			i += 1
		else:
			out += ch
	return out + "..."


func _on_mom_bad(_timeout: bool) -> void:
	pain += 4.0


func _animate(delta: float) -> void:
	shake = maxf(0.0, shake - delta * 2.5)
	flinch = maxf(0.0, flinch - delta * 2.0)
	var jitter := Vector3(sin(t * 61.0), sin(t * 47.0), 0) * 0.004 * (1.0 if drilling and state == S.PLAY else 0.0)
	cam.position = Vector3(0, 1.02 + flinch * 0.05, 0.05) + jitter + Vector3(sin(t * 33.0), cos(t * 29.0), 0) * 0.02 * shake
	cam.rotation_degrees = Vector3(26 + flinch * 6.0, sin(t * 0.3) * 1.5, 0)
	# il trapano entra dal basso a destra e vibra
	var dk := 1.0 if drilling else 0.0
	drill.position = Vector3(0.12, 1.1, -0.5).lerp(Vector3(0.35, 1.2, -0.55), 1.0 - dk * 0.85) + Vector3(sin(t * 80.0), cos(t * 71.0), 0) * 0.002 * dk
	drill.rotation_degrees = Vector3(-50, 35, -15)
	suction.position = Vector3(-0.12, 1.08, -0.5) + Vector3(sin(t * 1.3), 0, cos(t * 1.1)) * 0.005
	suction.rotation_degrees = Vector3(-50, -40, 10)
	if drill_snd != null:
		drill_snd.volume_db = lerpf(drill_snd.volume_db, -14.0 if drilling and state == S.PLAY else -40.0, minf(1.0, delta * 6.0))
		drill_snd.pitch_scale = 1.0 + (0.25 if nerve != 0 else 0.0) + sin(t * 3.0) * 0.03
	# mani che stringono i braccioli
	for k in 2:
		squeeze[k] = maxf(0.0, float(squeeze[k]) - delta * 2.5)
		var h: Node3D = hand_l if k == 0 else hand_r
		h.scale = Vector3(1.0 - 0.12 * float(squeeze[k]), 1.0 + 0.1 * float(squeeze[k]), 1.0)
	var want_sq := 1.0 if nerve != 0 else 0.0
	hand_l.rotation_degrees.z = lerpf(hand_l.rotation_degrees.z, 8.0 * want_sq, minf(1.0, delta * 8.0))
	hand_r.rotation_degrees.z = -hand_l.rotation_degrees.z
	# la lampada pulsa appena (ti acceca)
	lamp_light.light_energy = 6.0 + sin(t * 0.7) * 0.3
	# il dentista si avvicina quando trapana
	# il dentista si china un filo di piu' quando trapana (niente spostamenti del corpo: i piedi restano fermi)
	dentist.lean_extra = lerpf(dentist.lean_extra, 0.52 if drilling else 0.46, minf(1.0, delta * 3.0))
	_hold(dentist, 0, drill, Vector3(0.0, 0.028, 0.2), Vector3(0, 0, -1), Vector3(0, -1, 0))
	_hold(assistant, 1, suction, Vector3(-0.15, -0.055, 0.36), Vector3(0.12, 0.06, -0.3), Vector3(0, -1, 0))


# mano del medico sull'attrezzo: polso nel punto locale "wrist" dell'attrezzo, dita lungo "fingers", palmo verso "palm"
func _hold(g, side: int, tool: Node3D, wrist: Vector3, fingers: Vector3, palm: Vector3) -> void:
	var tb := tool.global_transform.basis
	var gb: Basis = (g as Node3D).global_transform.basis.inverse()
	var tgt := [(g as Node3D).to_local(tool.global_transform * wrist), gb * (tb * fingers.normalized()), gb * (tb * palm), "PRESA"]
	if side == 0:
		g.r_hold = tgt
	else:
		g.l_hold = tgt
