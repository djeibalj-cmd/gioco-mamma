extends "res://livello_base.gd"
# LIVELLO 14: LA DIVINA CHIAMATA - II. PURGATORIO (indovinelli, logica, ragionamento)
# Sei uscito dall'Inferno ai piedi della montagna del Purgatorio. Hai 7 "P" sulla fronte (i peccati verso la mamma).
# Su ogni cornice un angelo ti fa un indovinello: rispondi giusto e la P si cancella e sali; sbagli e scivoli giu'.
# Sulla cornice degli accidiosi c'e' il fiume da attraversare (mamma, suocera e torta: chi lasci con chi?).
#   A / S / D      rispondi all'angelo (prima, seconda, terza risposta)
#   E              usi un LUMINO dell'Inferno: toglie una risposta sbagliata (nel fiume: ti suggerisce la mossa)
#   SPAZIO         (solo nel fiume) attraversi con la barca
#   I / O / P      rispondi alla mamma, che intanto chiama
# Al tramonto in Purgatorio non si sale piu': se il sole cala prima della cima, game over.

const Commedia := preload("res://commedia.gd")
const Ragazza := preload("res://ragazza.gd")

const CORNICI := 7
const R_BASE := 24.0
const R_STEP := 2.4
const H_STEP := 4.2
const ANG_STEP := 0.95
const CLIMB_TIME := 2.4
const FEEDBACK_TIME := 1.3

const NOMI := [
	["I CORNICE - I SUPERBI", "Quelli che dicevano \"lo so, mamma\". Non lo sapevano. Ora portano un masso."],
	["II CORNICE - GLI INVIDIOSI", "Quelli che invidiavano il figlio della signora del terzo piano. Quello che e' medico."],
	["III CORNICE - GLI IRACONDI", "Quelli che sbuffavano al telefono. Qui c'e' fumo. Ovviamente."],
	["IV CORNICE - GLI ACCIDIOSI", "Quelli che dicevano \"dopo la richiamo\". Qui c'e' un fiume e una barca. Muoviti."],
	["V CORNICE - GLI AVARI", "Quelli che alla cena di Natale non portavano mai il dolce."],
	["VI CORNICE - I GOLOSI", "Quelli che aprivano il frigo della mamma prima di salutarla."],
	["VII CORNICE - I DISTRATTI", "Quelli che rispondevano \"si', si'\" senza ascoltare. Ultimo sforzo, figliolo."],
]

# indovinelli a scelta: {"q", "a": [3], "good": indice, "aiuto": spiegazione detta da Virgilio dopo}
const ENIGMI := [
	{"q": "La mamma di Mario ha tre figli. Il primo si chiama Qui, il secondo si chiama Quo. Come si chiama il terzo?", "a": ["Mario", "Qua", "Non si può sapere"], "good": 0,
		"aiuto": "Era Mario. Te l'ha detto all'inizio. Come tua madre: le cose te le dice, sei tu che non ascolti."},
	{"q": "La mamma ha chiamato alle 8:00, alle 8:01, alle 8:03, alle 8:07 e alle 8:15. Quando richiamerà?", "a": ["Alle 8:31", "Alle 8:23", "Alle 8:30"], "good": 0,
		"aiuto": "Ogni volta aspetta il doppio: 1, 2, 4, 8, 16 minuti. Alle 8:31. Puntuale come la morte."},
	{"q": "Se 3 mamme fanno 3 lasagne in 3 ore, in quante ore 6 mamme fanno 6 lasagne?", "a": ["3 ore", "6 ore", "Un'ora e mezza"], "good": 0,
		"aiuto": "3 ore. Ogni mamma fa la sua lasagna in 3 ore. E nessuna accetta aiuto."},
	{"q": "Zia Carmela dice: \"Zia Pina mente\". Zia Pina dice: \"Carmela e io mentiamo tutte e due\". Chi dice la verità?", "a": ["Solo Carmela", "Solo Pina", "Tutte e due"], "good": 0,
		"aiuto": "Se Pina dicesse il vero, mentirebbe anche lei: impossibile. Quindi Pina mente, e Carmela dice il vero. Per una volta."},
	{"q": "Il fermaporta della mamma è un mattone. Pesa un chilo più mezzo mattone. Quanto pesa il mattone?", "a": ["2 chili", "Un chilo e mezzo", "3 chili"], "good": 0,
		"aiuto": "Mezzo mattone pesa un chilo, quindi il mattone ne pesa 2. E fa malissimo sul piede."},
	{"q": "Una mamma ha 4 figli maschi e ogni figlio ha una sorella. Quanti figli ha in tutto?", "a": ["5", "8", "4"], "good": 0,
		"aiuto": "5. La sorella è una sola, per tutti. È quella che chiama la mamma ogni giorno, tra l'altro."},
	{"q": "Se ieri era il giorno dopo lunedì, che giorno è domani?", "a": ["Giovedì", "Mercoledì", "Martedì"], "good": 0,
		"aiuto": "Ieri martedì, oggi mercoledì, domani giovedì. Il giorno del bollito."},
	{"q": "Quante volte puoi togliere 5 da 25?", "a": ["Una volta sola", "5 volte", "Mai"], "good": 0,
		"aiuto": "Una volta: dopo non è più 25, è 20. Sembra un trucco, ed è un trucco."},
	{"q": "Un uomo guarda una foto e dice: \"Non ho fratelli né sorelle, ma il padre di quest'uomo è il figlio di mio padre\". Chi c'è nella foto?", "a": ["Suo figlio", "Lui stesso", "Suo padre"], "good": 0,
		"aiuto": "Il figlio di suo padre è lui stesso. Quindi nella foto c'è suo figlio. Che non chiama mai, scommetto."},
	{"q": "2, 6, 12, 20, 30... Quante polpette ci saranno nel prossimo piatto?", "a": ["42", "40", "36"], "good": 0,
		"aiuto": "Si aggiunge 4, poi 6, poi 8, poi 10, poi 12: 42. Le porzioni della mamma crescono sempre."},
	{"q": "Al telefono con la mamma: cosa si rompe appena lo nomini?", "a": ["Il silenzio", "Il telefono", "La pace in famiglia"], "good": 0,
		"aiuto": "Il silenzio. Anche se, a pensarci, pure la pace in famiglia non scherza."},
	{"q": "Sono le 3 e un quarto, l'ora in cui dovevi essere a casa. Che angolo fanno le lancette dell'orologio?", "a": ["7 gradi e mezzo", "Zero gradi", "15 gradi"], "good": 0,
		"aiuto": "La lancetta delle ore si è spostata di un quarto d'ora: 7 gradi e mezzo. Sei in ritardo anche di 7 gradi e mezzo."},
	{"q": "La mamma è più vecchia di zia Pina. Zia Carmela è più giovane di zia Pina. Chi è la più giovane?", "a": ["Zia Carmela", "Zia Pina", "La mamma"], "good": 0,
		"aiuto": "Carmela. Ma non dirglielo: si offende lo stesso, non si sa come."},
	{"q": "Un chilo di polpette della mamma o un chilo di piume: cosa pesa di più?", "a": ["Pesano uguale", "Le polpette", "Le piume"], "good": 0,
		"aiuto": "Pesano uguale. Un chilo è un chilo. Anche se le polpette restano sullo stomaco tre giorni."},
	{"q": "La mamma dice sempre la verità e il giorno dopo ripete l'esatto contrario. Oggi dice: \"Ieri ho detto che oggi saresti venuto\". Ieri cosa ha detto?", "a": ["Che oggi saresti venuto", "Che non saresti venuto", "Niente"], "good": 0,
		"aiuto": "Oggi dice la verità su ieri: ieri ha detto che oggi venivi. Quindi... vai."},
]

# il fiume: chi va dove. Lati: 0 = qui, 1 = l'altra riva
const PASS := ["MAMMA", "SUOCERA", "TORTA"]
const PASS_COL := [Color(0.95, 0.55, 0.7), Color(0.55, 0.75, 0.45), Color(0.95, 0.8, 0.45)]


class Enigma extends Control:
	var level                        # il livello (per leggere lo stato)
	var t := 0.0
	var font_b: Font
	var font_m: Font

	func _process(delta: float) -> void:
		t += delta
		queue_redraw()

	func _panel(r: Rect2, bg: Color, border: Color, w: int = 3) -> void:
		var sb := StyleBoxFlat.new()
		sb.bg_color = bg
		sb.set_corner_radius_all(18)
		sb.border_color = border
		sb.set_border_width_all(w)
		draw_style_box(sb, r)

	func _draw() -> void:
		if level == null:
			return
		var L = level
		# le 7 P sulla fronte (in alto al centro)
		var px := 470.0
		draw_string(font_m, Vector2(px - 6, 30), tr("LE P SULLA TUA FRONTE"), HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(0.9, 0.92, 1.0, 0.85))
		for i in CORNICI:
			var done: bool = i < int(L.cornice)
			var c := Color(0.75, 0.15, 0.12) if not done else Color(0.5, 0.55, 0.6, 0.35)
			var p := Vector2(px + float(i) * 34.0, 64)
			draw_string(font_b, p, "P", HORIZONTAL_ALIGNMENT_LEFT, -1, 30, c)
			if done:
				draw_line(p + Vector2(-3, -10), p + Vector2(24, -14), Color(1, 1, 1, 0.8), 3.0)
		# lumini
		draw_string(font_b, Vector2(34, 280), tr("LUMINI x %d   (E = aiuto)") % int(L.lumini), HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color(1.0, 0.82, 0.45))
		if not L.panel_on:
			return
		var r := Rect2(Vector2(30, 292), Vector2(820, 330))
		_panel(r, Color(0.05, 0.06, 0.1, 0.86), Color(0.85, 0.9, 1.0, 0.75))
		var title: String = tr(NOMI[mini(int(L.cornice), CORNICI - 1)][0])
		draw_string(font_b, r.position + Vector2(24, 40), title, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color(1.0, 0.92, 0.6))
		draw_string(font_m, r.position + Vector2(r.size.x - 200, 40), tr("L'ANGELO CHIEDE"), HORIZONTAL_ALIGNMENT_RIGHT, 176, 14, Color(0.8, 0.85, 1.0, 0.7))
		# tempo per rispondere
		var f: float = clampf(float(L.r_timer) / maxf(0.01, float(L.r_limit)), 0.0, 1.0)
		draw_rect(Rect2(r.position + Vector2(24, 54), Vector2((r.size.x - 48) * f, 6)), Color(1.0, 0.85, 0.3).lerp(Color(1, 0.3, 0.2), 1.0 - f))
		if L.kind == "fiume":
			_draw_fiume(r)
		else:
			_draw_scelta(r)

	func _draw_scelta(r: Rect2) -> void:
		var L = level
		draw_multiline_string(font_b, r.position + Vector2(24, 92), tr(str(L.cur["q"])), HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 48, 21, 3, Color(1, 1, 1))
		var keys := ["A", "S", "D"]
		for i in 3:
			var y := r.position.y + 162.0 + float(i) * 54.0
			var rr := Rect2(Vector2(r.position.x + 24, y), Vector2(r.size.x - 48, 46))
			var bg := Color(1, 1, 1, 0.08)
			var gone: bool = L.removed.has(i)
			if L.picked == i:
				bg = Color(0.2, 0.8, 0.35, 0.6) if L.picked_ok else Color(0.9, 0.2, 0.15, 0.6)
			elif L.picked >= 0 and i == L.good_slot:
				bg = Color(0.2, 0.8, 0.35, 0.35)
			_panel(rr, bg, Color(1, 1, 1, 0.15), 1)
			_panel(Rect2(rr.position + Vector2(8, 6), Vector2(34, 34)), Color(0.85, 0.9, 1.0, 0.9 if not gone else 0.2), Color(0, 0, 0, 0), 0)
			draw_string(font_b, rr.position + Vector2(8, 31), keys[i], HORIZONTAL_ALIGNMENT_CENTER, 34, 20, Color(0.05, 0.06, 0.12))
			var col := Color(1, 1, 1) if not gone else Color(1, 1, 1, 0.25)
			draw_string(font_m, rr.position + Vector2(58, 31), tr(str(L.cur["a"][L.order_r[i]])), HORIZONTAL_ALIGNMENT_LEFT, rr.size.x - 70, 20, col)
			if gone:
				draw_line(rr.position + Vector2(56, 24), rr.position + Vector2(rr.size.x - 20, 24), Color(1, 0.6, 0.3, 0.8), 2.0)

	func _draw_fiume(r: Rect2) -> void:
		var L = level
		draw_multiline_string(font_m, r.position + Vector2(24, 88), tr("Porta tutti sull'altra riva. In barca ci stai tu più UNO solo.\nSe lasci sole MAMMA e SUOCERA, litigano. Se lasci sole MAMMA e TORTA (della suocera), la mamma la butta."),
			HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 48, 16, 4, Color(0.92, 0.95, 1.0))
		var bank_l := Rect2(r.position + Vector2(24, 140), Vector2(170, 130))
		var bank_r := Rect2(r.position + Vector2(r.size.x - 194, 140), Vector2(170, 130))
		var river := Rect2(Vector2(bank_l.end.x, bank_l.position.y), Vector2(bank_r.position.x - bank_l.end.x, 130))
		draw_rect(bank_l, Color(0.35, 0.5, 0.25, 0.9))
		draw_rect(bank_r, Color(0.35, 0.5, 0.25, 0.9))
		draw_rect(river, Color(0.15, 0.35, 0.6, 0.9))
		for k in 5:
			var wy := river.position.y + 14.0 + float(k) * 25.0
			var wx := river.position.x + fposmod(t * 40.0 + float(k) * 50.0, river.size.x - 40.0)
			draw_line(Vector2(wx, wy), Vector2(wx + 26, wy), Color(0.6, 0.8, 1.0, 0.5), 2.0)
		# la barca
		var bx: float = lerpf(river.position.x + 10.0, river.end.x - 200.0, float(L.boat_x))
		var boat := Rect2(Vector2(bx, river.position.y + 60), Vector2(190, 40))
		draw_colored_polygon(PackedVector2Array([boat.position, Vector2(boat.end.x, boat.position.y), Vector2(boat.end.x - 20, boat.end.y), Vector2(boat.position.x + 20, boat.end.y)]), Color(0.55, 0.35, 0.18))
		_chip(Vector2(boat.position.x + 30, boat.position.y - 4), "TU", Color(0.6, 0.7, 1.0))
		if int(L.in_boat) >= 0:
			_chip(Vector2(boat.position.x + 125, boat.position.y - 4), PASS[int(L.in_boat)], PASS_COL[int(L.in_boat)])
		var keys := ["A", "S", "D"]
		var nl := 0
		var nr := 0
		for i in 3:
			if int(L.in_boat) == i:
				continue
			var side: int = L.side[i]
			var b := bank_l if side == 0 else bank_r
			var k := nl if side == 0 else nr
			_chip(b.position + Vector2(85, 26 + float(k) * 40.0), PASS[i], PASS_COL[i])
			if side == 0:
				nl += 1
			else:
				nr += 1
		var hint := ""
		for i in 3:
			hint += "%s = %s    " % [keys[i], tr(PASS[i])]
		draw_string(font_m, r.position + Vector2(24, r.size.y - 44), hint + tr("SPAZIO = attraversa"), HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 48, 16, Color(1.0, 0.92, 0.6))
		if str(L.hint_txt) != "":
			draw_string(font_b, r.position + Vector2(24, r.size.y - 16), str(L.hint_txt), HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 48, 16, Color(1.0, 0.75, 0.35))

	func _chip(c: Vector2, txt: String, col: Color) -> void:
		var w := 120.0 if txt.length() > 3 else 54.0
		var rr := Rect2(c - Vector2(w * 0.5, 20), Vector2(w, 36))
		_panel(rr, col, Color(0, 0, 0, 0.6), 2)
		draw_string(font_b, rr.position + Vector2(0, 25), tr(txt), HORIZONTAL_ALIGNMENT_CENTER, w, 16, Color(0.08, 0.06, 0.08))


var cam: Camera3D
var ui: Enigma
var sun: DirectionalLight3D
var sky_mat: ProceduralSkyMaterial
var env: Environment
var angel_root: Node3D
var angel
var wings: Array[Node3D] = []

# stato dell'indovinello
var cornice := 0                 # cornici superate (= P cancellate)
var kind := ""                   # "scelta" | "fiume"
var cur: Dictionary = {}
var order_r: Array = [0, 1, 2]
var good_slot := 0
var removed: Array = []
var picked := -1
var picked_ok := false
var r_timer := 30.0
var r_limit := 30.0
var phase := "riddle"            # "riddle" | "feedback" | "climb"
var phase_t := 0.0
var panel_on := false
var pool: Array = []
var lumini := 0
var errori := 0
var sbagli := 0
var cam_from := Transform3D()
var cam_to := Transform3D()
var fall := false
# fiume
var side := [0, 0, 0]
var boat_side := 0
var boat_x := 0.0
var in_boat := -1
var crossing := false
var hint_txt := ""


func _init() -> void:
	level_num = 14
	level_name = "PURGATORIO"
	level_time = 200.0
	next_scene = "res://paradiso3d.tscn"
	music_file = "musica_purgatorio.ogg"
	music_db = -12.0
	q_slow = 7.5
	q_fast = 5.5
	gap_min = 3.0
	gap_max = 5.5
	intro_text = "Sei uscito dall'Inferno ai piedi della montagna del Purgatorio.\nHai 7 P sulla fronte: i peccati contro la mamma.\nSu ogni cornice un angelo ti fa un indovinello. Giusto: la P si cancella e sali.\nSbagliato: scivoli giù di una cornice.\n\nA / S / D    rispondi all'angelo\nE    usi un lumino (toglie una risposta sbagliata)\nI / O / P    rispondi alla mamma (che intanto chiama)\n\nArriva in cima prima del tramonto."
	win_text = "Le 7 P sono sparite. Sei in cima, nel giardino dell'Eden.\nVirgilio: \"Io qui mi fermo. Da qui in su ti accompagna tua madre.\nCioè, ti aspetta. Lassù. Con le mani sui fianchi.\""
	ansia_lose_text = "La mamma ha chiamato l'angelo portinaio.\nTi hanno rimandato giù con un biglietto:\n\"Prima richiama tua madre.\""
	mom_questions = [
		{"q": "Che stai facendo? Sento una voce che fa domande.", "a": ["Un quiz, mamma. Per beneficenza.", "Mi sta interrogando un angelo", "Niente, lascia stare"], "good": 0},
		{"q": "Sei in montagna? Ti sei portato la giacca a vento?", "a": ["Sì, ce l'ho addosso", "Mamma, è il Purgatorio", "Ho solo la maglietta"], "good": 0},
		{"q": "Lo sai quanto fa 7 per 8? Perché tuo cugino lo sa.", "a": ["56, mamma", "Mamma, ho già i miei indovinelli", "63"], "good": 0},
		{"q": "Mi hanno detto che hai una P sulla fronte. Cos'è, un tatuaggio?", "a": ["È un pennarello, va via", "È un peccato. Sette, veramente.", "Sì, ti piace?"], "good": 0},
		{"q": "Hai detto all'angelo che sei mio figlio? Magari ti fa lo sconto.", "a": ["Gliel'ho detto, mamma", "Qui non fanno sconti", "No, mi vergognavo"], "good": 0},
		{"q": "A che cornice sei? Tua cugina è già in cima da due ore.", "a": ["Sto salendo, mamma", "Mia cugina bara", "Alla prima, sono scivolato"], "good": 0},
		{"q": "Ti stai coprendo? Al tramonto in montagna fa freddo.", "a": ["Sì, mamma, tranquilla", "Al tramonto qui finisce tutto", "Ho caldo"], "good": 0},
	]


# ------------------------------------------------------------ scena

func _radius(k: int) -> float:
	return R_BASE - float(k) * R_STEP


func _build_level() -> void:
	env = make_env({"ambient_light_energy": 0.42, "tonemap_exposure": 1.0, "adjustment_contrast": 1.12, "glow_intensity": 0.8, "glow_bloom": 0.08,
		"fog_enabled": true, "fog_light_color": Color(0.85, 0.75, 0.7), "fog_density": 0.004, "fog_sky_affect": 0.2}, {
		"sky_top_color": Color(0.35, 0.55, 0.85), "sky_horizon_color": Color(1.0, 0.82, 0.62),
		"ground_bottom_color": Color(0.2, 0.3, 0.45), "ground_horizon_color": Color(0.9, 0.8, 0.7), "sun_angle_max": 30.0, "sun_curve": 0.1})
	var sky: Sky = env.sky
	sky_mat = sky.sky_material
	sun = DirectionalLight3D.new()
	Forme.put(sun, {"light_color": Color(1.0, 0.88, 0.72), "light_energy": 1.85, "shadow_enabled": QUALITY >= 1, "light_angular_distance": 0.6, "shadow_blur": 1.2})
	add_child(sun)
	var rock := Forme.mat("roccia_purgatorio", "roccia", {"albedo_color": Color(0.82, 0.78, 0.72), "uv1_triplanar": true, "uv1_scale": Vector3(0.25, 0.25, 0.25)})
	var floor_m := Forme.mat("cornice_purgatorio", "lastre", {"albedo_color": Color(0.88, 0.85, 0.8), "uv1_triplanar": true, "uv1_scale": Vector3(0.35, 0.35, 0.35)})
	var grass := Forme.mat("prato_eden", "fogliame", {"albedo_color": Color(0.55, 0.85, 0.45), "uv1_triplanar": true, "uv1_scale": Vector3(0.4, 0.4, 0.4)})
	for k in CORNICI + 1:
		var y := float(k) * H_STEP
		var r := _radius(k)
		# pavimento della cornice e parete di roccia sopra
		Forme.mi(self, Forme.cyl(r, r + 0.4, 0.6, 48), floor_m if k < CORNICI else grass, Vector3(0, y - 0.3, 0))
		if k < CORNICI:
			Forme.mi(self, Forme.cyl(r - R_STEP, r - 1.6, H_STEP, 48), rock, Vector3(0, y + H_STEP * 0.5, 0))
	# sotto: lo scoglio e il mare
	Forme.mi(self, Forme.cyl(R_BASE + 0.4, R_BASE + 12.0, 14.0, 48), rock, Vector3(0, -7.3, 0))
	var sea := Forme.mat("mare_purgatorio", "", {"albedo_color": Color(0.12, 0.3, 0.45), "roughness": 0.08, "metallic": 0.3})
	Forme.mi(self, Forme.plane(600, 600), sea, Vector3(0, -12.0, 0), Vector3.ZERO, Vector3.ONE, false)
	# in cima: il giardino dell'Eden (un albero e un cancelletto)
	var top_y := float(CORNICI) * H_STEP
	var bark := Forme.mat("corteccia_eden", "corteccia", {"uv1_triplanar": true})
	var leaves := Forme.mat("chioma_eden", "fogliame", {"albedo_color": Color(0.5, 0.85, 0.4), "uv1_triplanar": true})
	Forme.mi(self, Forme.cyl(0.35, 0.5, 4.0, 12), bark, Vector3(0, top_y + 2.0, 0))
	for k in 5:
		Forme.mi(self, Forme.sphere(1.6, 14), leaves, Vector3(cos(k * 1.3) * 1.2, top_y + 4.3 + float(k % 2) * 0.6, sin(k * 1.3) * 1.2))
	# anime penitenti sulle cornici (portano massi, stanno sedute, guardano il vuoto)
	var soul := Forme.mat("anima_purgatorio", "lino", {"albedo_color": Color(0.85, 0.82, 0.78), "roughness": 0.9})
	var stone := Forme.mat("masso_superbi", "roccia", {"albedo_color": Color(0.7, 0.68, 0.65), "uv1_triplanar": true})
	for k in CORNICI:
		for j in 3:
			var a := float(k) * ANG_STEP + 0.9 + float(j) * 0.55
			var r := _radius(k) - 0.9
			var p := Vector3(cos(a) * r, float(k) * H_STEP, sin(a) * r)
			var bent := 40.0 if k == 0 else 10.0
			var s := Node3D.new()
			s.position = p
			s.rotation.y = -a
			add_child(s)
			Forme.mi(s, Forme.capsule(0.22, 1.4), soul, Vector3(0, 0.7, 0), Vector3(bent, 0, 0))
			Forme.mi(s, Forme.sphere(0.15, 10), soul, Vector3(0, 1.4 - bent * 0.006, bent * 0.008))
			if k == 0:
				Forme.mi(s, Forme.sphere(0.5, 10), stone, Vector3(0, 1.45, -0.25), Vector3.ZERO, Vector3(1.1, 0.8, 1.0))
	cam = make_camera(62.0, 400.0)
	add_child(cam)
	_build_angel()
	cam.transform = _cam_at(0)
	_place_angel(0)


func _cam_at(k: int) -> Transform3D:
	# sulla cornice k, verso l'angelo che sta un po' piu' avanti; la parete e' a sinistra, il vuoto a destra
	var a := float(k) * ANG_STEP
	var r := _radius(k) - 1.0
	var p := Vector3(cos(a) * r, float(k) * H_STEP + 1.65, sin(a) * r)
	var aa := a + 0.24
	var target := Vector3(cos(aa) * (r - 0.3), float(k) * H_STEP + 0.7, sin(aa) * (r - 0.3))
	return Transform3D(Basis.looking_at(target - p, Vector3.UP), p)


# L'ANGELO: figura intera in piedi sulla cornice. Tunica bianca lunga fino ai piedi (con le pieghe), cintura
# d'oro, sandali, capelli biondi, aureola che segue la testa, due grandi ali di piume vere (tre strati: remiganti
# lunghe, copritrici medie, copritrici piccole) attaccate alle scapole. Benedice con la destra e con la sinistra
# tiene la pergamena degli indovinelli. Fermo sul posto: le ali respirano appena.
const ANGEL_HIP := 0.95
const STAIR_H := 0.8

func _build_angel() -> void:
	angel_root = Node3D.new()
	add_child(angel_root)
	# la scala di pietra scavata nella montagna (verso la cornice di sopra): l'angelo sta in cima, sul pianerottolo
	var stone := Forme.mat("scala_purgatorio", "lastre", {"albedo_color": Color(0.86, 0.83, 0.78), "uv1_triplanar": true, "uv1_scale": Vector3(0.5, 0.5, 0.5)})
	Forme.mi(angel_root, Forme.box(1.9, STAIR_H, 1.1), stone, Vector3(0, STAIR_H * 0.5, -0.25))
	for k in 3:
		var h := STAIR_H * float(k + 1) / 4.0
		Forme.mi(angel_root, Forme.box(1.9, h, 0.3), stone, Vector3(0, h * 0.5, 0.3 + 0.3 * float(3 - k) + 0.15 - 0.3))
	var fig := Node3D.new()
	fig.position = Vector3(0, STAIR_H, -0.2)
	angel_root.add_child(fig)
	angel = Ragazza.new()
	angel.variant = "figlio"
	angel.standing = true
	angel.look = {"capelli": Color(0.92, 0.72, 0.32), "maglia": Color(0.97, 0.96, 0.93), "pelle": Color(0.97, 0.84, 0.74), "calvo": false, "baffi": false, "sudore": false}
	angel.position = Vector3(0, ANGEL_HIP - Ragazza.PELVIS.y, 0)
	fig.add_child(angel)
	angel.set_mode("ascolta")
	# benedice con la destra (palmo in avanti, dita in su), con la sinistra stringe la pergamena davanti al petto
	angel.r_hold = [Vector3(-0.27, 1.13, 0.2), Vector3(0.05, 1.0, 0.15), Vector3(0.0, 0.0, 1.0), "PIATTA"]
	angel.l_hold = [Vector3(0.12, 0.83, 0.3), Vector3(-0.85, 0.15, 0.4), Vector3(-0.2, 0.0, -1.0), "PRESA"]
	var robe := Forme.mat("tunica_angelo", "lino", {"albedo_color": Color(0.9, 0.89, 0.86), "uv1_triplanar": true, "uv1_scale": Vector3(3, 3, 3),
		"roughness": 0.85, "rim_enabled": true, "rim": 0.35, "rim_tint": 0.3})
	var gold := Forme.mat("oro_angelo", "", {"albedo_color": Color(1.0, 0.78, 0.32), "metallic": 1.0, "roughness": 0.25})
	var skin := Forme.mat("piedi_angelo", "pelle_umana", {"albedo_color": Color(0.97, 0.84, 0.74)})
	var leather := Forme.mat("sandali_angelo", "", {"albedo_color": Color(0.5, 0.33, 0.18), "roughness": 0.6})
	# tunica: dalla vita fino a terra, svasata, con le pieghe (lathe con l'ondulazione), un po' schiacciata davanti-dietro
	var prof := Forme.pts([[0.34, 0.03], [0.32, 0.2], [0.27, 0.48], [0.21, 0.75], [0.175, ANGEL_HIP - 0.02], [0.165, ANGEL_HIP + 0.04], [0.0, ANGEL_HIP + 0.04]])
	Forme.mi(fig, Forme.lathe("tunica_angelo", prof, 48, 0.0, 0.06, 15), robe, Vector3.ZERO, Vector3.ZERO, Vector3(1.0, 1.0, 0.8))
	# orlo d'oro e cintura di cordone d'oro coi due capi che pendono
	var hem := TorusMesh.new()
	Forme.put(hem, {"inner_radius": 0.33, "outer_radius": 0.35, "rings": 48, "ring_segments": 6})
	Forme.mi(fig, hem, gold, Vector3(0, 0.04, 0), Vector3.ZERO, Vector3(1.0, 1.0, 0.8), false)
	var belt := TorusMesh.new()
	Forme.put(belt, {"inner_radius": 0.16, "outer_radius": 0.185, "rings": 36, "ring_segments": 8})
	Forme.mi(fig, belt, gold, Vector3(0, ANGEL_HIP - 0.02, 0), Vector3.ZERO, Vector3(1.0, 1.0, 0.82), false)
	for k in 2:
		Forme.mi(fig, Forme.capsule(0.012, 0.34 - float(k) * 0.06), gold, Vector3(0.05 + float(k) * 0.035, ANGEL_HIP - 0.2 + float(k) * 0.03, 0.15), Vector3(4, 0, 6.0 - float(k) * 8.0), Vector3.ONE, false)
	# piedi nei sandali che spuntano dall'orlo
	for sx in [-1.0, 1.0]:
		Forme.mi(fig, Forme.capsule(0.04, 0.22), skin, Vector3(sx * 0.09, 0.035, 0.22), Vector3(90, 0, 0), Vector3(1.0, 1.0, 0.7))
		Forme.mi(fig, Forme.rbox(0.09, 0.015, 0.24, 0.006), leather, Vector3(sx * 0.09, 0.008, 0.22))
		for z in [0.16, 0.26]:
			Forme.mi(fig, Forme.box(0.085, 0.012, 0.018), leather, Vector3(sx * 0.09, 0.055, z), Vector3.ZERO, Vector3.ONE, false)
	# ali
	for sx in [-1.0, 1.0]:
		var w := _ala(sx)
		w.position = Vector3(sx * 0.07, ANGEL_HIP + 0.4, -0.14)
		fig.add_child(w)
		wings.append(w)
	# luce calda propria (si stacca dal cielo chiaro)
	var glow := OmniLight3D.new()
	glow.position = Vector3(0, 1.6, 0.9)
	Forme.put(glow, {"light_color": Color(1.0, 0.92, 0.75), "light_energy": 0.3, "omni_range": 3.0, "shadow_enabled": false})
	fig.add_child(glow)
	_angel_props_pending = true


var _angel_props_pending := false

# aureola sulla testa e pergamena in mano: si attaccano quando testa e mani esistono (primo fotogramma)
func _angel_props() -> void:
	if angel.head == null or angel.hands.size() < 2:
		return
	_angel_props_pending = false
	var gold := Forme.mat("aureola", "", {"albedo_color": Color(1, 0.85, 0.35), "emission_enabled": true, "emission": Color(1.0, 0.8, 0.3), "emission_energy_multiplier": 3.0})
	var halo := TorusMesh.new()
	Forme.put(halo, {"inner_radius": 0.11, "outer_radius": 0.13, "rings": 32, "ring_segments": 8})
	Forme.mi(angel.head, halo, gold, Vector3(0, 0.2, -0.04), Vector3(14, 0, 0), Vector3.ONE, false)
	# pergamena arrotolata stretta nella sinistra, con i due rotoli alle estremita'
	var paper := Forme.mat("pergamena", "", {"albedo_color": Color(0.93, 0.85, 0.66), "roughness": 0.8})
	var hand: Node3D = angel.hands[1]
	var sc := Node3D.new()
	sc.position = Vector3(0.0, 0.06, 0.035)
	hand.add_child(sc)
	Forme.mi(sc, Forme.cyl(0.022, 0.022, 0.3, 14), paper, Vector3.ZERO, Vector3(0, 0, 90))
	for sx in [-1.0, 1.0]:
		Forme.mi(sc, Forme.cyl(0.028, 0.028, 0.02, 14), Forme.mat("oro_angelo", "", {}), Vector3(sx * 0.15, 0, 0), Vector3(0, 0, 90))


static var _piuma: ArrayMesh = null

# una piuma: lama piatta affusolata lunga 1 lungo +Y, col rachide in rilievo, incurvata all'indietro
static func _piuma_mesh() -> ArrayMesh:
	if _piuma != null:
		return _piuma
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 12
	var rows: Array = []
	for i in n + 1:
		var t := float(i) / n
		var w := 0.13 * pow(sin(PI * clampf(t * 0.95 + 0.04, 0.0, 1.0)), 0.55)
		var z := -0.06 * t * t
		rows.append([Vector3(-w, t, z - 0.01), Vector3(0, t, z + 0.008), Vector3(w * 0.8, t, z - 0.01)])
	for i in n:
		for j in 2:
			var a: Vector3 = rows[i][j]
			var b: Vector3 = rows[i][j + 1]
			var c2: Vector3 = rows[i + 1][j]
			var d: Vector3 = rows[i + 1][j + 1]
			for v in [a, c2, b, b, c2, d]:
				st.set_normal(Vector3(0, 0, 1))
				st.set_uv(Vector2(v.x + 0.5, v.y))
				st.add_vertex(v)
	st.generate_normals()
	_piuma = st.commit()
	return _piuma


# un'ala (sx = -1 destra, +1 sinistra): l'osso sale verso l'esterno e indietro; le piume pendono dall'osso,
# corte verso la spalla, lunghissime verso la punta, aperte a ventaglio
func _ala(sx: float) -> Node3D:
	var w := Node3D.new()
	var feather := Forme.mat("piume_angelo", "", {"albedo_color": Color(0.9, 0.89, 0.86), "roughness": 0.75, "cull_mode": BaseMaterial3D.CULL_DISABLED,
		"rim_enabled": true, "rim": 0.4, "rim_tint": 0.2, "liscio": true})
	var feather2 := Forme.mat("piume_angelo_copritrici", "", {"albedo_color": Color(0.84, 0.82, 0.78), "roughness": 0.8, "cull_mode": BaseMaterial3D.CULL_DISABLED,
		"rim_enabled": true, "rim": 0.35, "rim_tint": 0.2, "liscio": true})
	var bone := [Vector3(0, 0, 0), Vector3(0.22, 0.2, -0.1), Vector3(0.42, 0.46, -0.2), Vector3(0.56, 0.78, -0.26)]
	var pm := _piuma_mesh()
	var N := 20
	for i in N:
		var s := float(i) / float(N - 1)
		var f := s * 3.0
		var seg := mini(int(f), 2)
		var pos: Vector3 = (bone[seg] as Vector3).lerp(bone[seg + 1], f - float(seg))
		pos.x *= sx
		# angolo nel piano dell'ala: da "giu' verso l'esterno" (spalla) a "fuori e in su" (punta)
		var th := deg_to_rad(lerpf(-100.0, 28.0, pow(s, 1.25)))
		var dir := Vector3(cos(th) * sx, sin(th), -0.12).normalized()
		var L := lerpf(0.42, 1.0, pow(s, 0.8))
		for layer in 3:
			var ll: float = [1.0, 0.58, 0.3][layer] * L
			var wsc: float = [1.0, 1.25, 1.4][layer]
			var zoff: float = [0.0, 0.025, 0.05][layer]
			var x := dir.cross(Vector3(0, 0, 1)).normalized()
			var zz := x.cross(dir).normalized()
			var b := Basis(x * wsc * ll * 0.9, dir * ll, zz * ll)
			var mi := MeshInstance3D.new()
			mi.mesh = pm
			mi.material_override = feather if layer == 0 else feather2
			mi.transform = Transform3D(b, pos + Vector3(0, 0, zoff) - dir * 0.04)
			w.add_child(mi)
	# il "braccio" dell'ala coperto di piumino
	Forme.mi(w, Forme.tube("osso_ala_%d" % int(sx), [bone[0] * Vector3(sx, 1, 1), bone[1] * Vector3(sx, 1, 1), bone[2] * Vector3(sx, 1, 1), bone[3] * Vector3(sx, 1, 1)], 0.045, 8), feather2)
	return w


func _place_angel(k: int) -> void:
	var a := float(k) * ANG_STEP + 0.3
	var r := _radius(k) - 0.8
	var p := Vector3(cos(a) * r, float(k) * H_STEP, sin(a) * r)
	var c: Vector3 = _cam_at(k).origin
	angel_root.position = p
	angel_root.look_at(Vector3(c.x, p.y, c.z), Vector3.UP)
	angel_root.rotate_object_local(Vector3.UP, PI)
	angel.look_target = c


func _after_hud() -> void:
	var lay := CanvasLayer.new()
	lay.layer = 4
	add_child(lay)
	ui = Enigma.new()
	ui.level = self
	ui.size = Vector2(1280, 720)
	ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.font_b = load("res://assets/font/Poppins-Bold.ttf")
	ui.font_m = load("res://assets/font/Poppins-Medium.ttf")
	lay.add_child(ui)
	var d := Commedia.carica()
	lumini = int(d["lumini"])
	sbagli = int(d["sbagli"])
	pool = ENIGMI.duplicate()
	pool.shuffle()


func _on_start() -> void:
	hud.say("Nonno Virgilio", "La montagna del Purgatorio. Qui si ragiona. Lo so, non è il tuo forte.", Commedia.VIRGILIO_COL)
	_new_riddle()


# ------------------------------------------------------------ indovinelli

func _new_riddle() -> void:
	removed = []
	picked = -1
	hint_txt = ""
	phase = "riddle"
	panel_on = true
	hud.notice(tr(NOMI[cornice][0]))
	if cornice == 3:
		kind = "fiume"
		side = [0, 0, 0]
		boat_side = 0
		boat_x = 0.0
		in_boat = -1
		crossing = false
		r_limit = 70.0
	else:
		kind = "scelta"
		if pool.is_empty():
			pool = ENIGMI.duplicate()
			pool.shuffle()
		cur = pool.pop_back()
		order_r = [0, 1, 2]
		order_r.shuffle()
		good_slot = order_r.find(int(cur["good"]))
		r_limit = lerpf(32.0, 22.0, clampf(t_play / level_time, 0.0, 1.0))
	r_timer = r_limit
	angel.set_mode("parla")
	angel.talking = true
	get_tree().create_timer(1.4, false).timeout.connect(func(): angel.talking = false)
	hud.say("Nonno Virgilio", NOMI[cornice][1], Commedia.VIRGILIO_COL)


func _level_key(k: int) -> void:
	if phase != "riddle":
		return
	var slot := -1
	if k == KEY_A or k == KEY_LEFT:
		slot = 0
	elif k == KEY_S or k == KEY_DOWN:
		slot = 1
	elif k == KEY_D or k == KEY_RIGHT:
		slot = 2
	if k == KEY_E:
		_use_lumino()
		return
	if kind == "fiume":
		if slot >= 0:
			_fiume_toggle(slot)
		elif k == KEY_SPACE:
			_fiume_cross()
		return
	if slot >= 0 and not removed.has(slot):
		_pick(slot)


func _use_lumino() -> void:
	if lumini <= 0:
		hud.notice(tr("Niente lumini! (si raccolgono all'Inferno)"))
		return
	if kind == "fiume":
		lumini -= 1
		hint_txt = tr("Lumino: ") + _fiume_hint()
		Forme.sfx(self, "fiammella.wav", -4.0)
		return
	var wrong: Array = []
	for i in 3:
		if i != good_slot and not removed.has(i):
			wrong.append(i)
	if wrong.is_empty():
		return
	lumini -= 1
	removed.append(wrong[rng.randi() % wrong.size()])
	Forme.sfx(self, "fiammella.wav", -4.0)
	hud.notice(tr("Il lumino brucia una risposta sbagliata"))


func _pick(slot: int) -> void:
	picked = slot
	picked_ok = slot == good_slot
	_resolve(picked_ok, "")


func _resolve(ok: bool, why: String) -> void:
	phase = "feedback"
	phase_t = FEEDBACK_TIME + (0.8 if not ok else 0.0)
	if ok:
		Forme.sfx(self, "arpa_giusto.wav", -3.0)
		hud.notice(tr("GIUSTO! La P si cancella."))
		if kind == "scelta":
			hud.say("Nonno Virgilio", str(cur["aiuto"]), Commedia.VIRGILIO_COL)
	else:
		errori += 1
		Forme.sfx(self, "scivolone.wav", -2.0)
		hud.notice(why if why != "" else tr("SBAGLIATO! Scivoli giù..."))
		if kind == "scelta":
			hud.say("Nonno Virgilio", str(cur["aiuto"]), Commedia.VIRGILIO_COL)
	fall = not ok


func _next_step() -> void:
	panel_on = false
	var from := cornice
	if fall:
		cornice = maxi(0, cornice - 1)
	else:
		cornice += 1
	if cornice >= CORNICI:
		_win_top()
		return
	phase = "climb"
	phase_t = CLIMB_TIME
	cam_from = cam.transform
	cam_to = _cam_at(cornice)
	if from != cornice:
		_place_angel(cornice)


func _win_top() -> void:
	_begin_ending()
	phase = "top"
	phase_t = 3.0
	cam_from = cam.transform
	var top_y := float(CORNICI) * H_STEP
	var p := Vector3(6.0, top_y + 1.7, 6.0)
	cam_to = Transform3D(Basis.looking_at(Vector3(0, top_y + 3.0, 0) - p, Vector3.UP), p)
	hud.say("Nonno Virgilio", "Ce l'hai fatta. Io mi fermo qui: in Paradiso non mi fanno entrare, ho ancora il debito col bar.", Commedia.VIRGILIO_COL)


# ------------------------------------------------------------ fiume

func _fiume_toggle(i: int) -> void:
	if crossing:
		return
	if in_boat == i:
		in_boat = -1
		side[i] = boat_side
		Forme.sfx(self, "click.wav", -8.0)
	elif in_boat < 0 and int(side[i]) == boat_side:
		in_boat = i
		side[i] = -1
		Forme.sfx(self, "click.wav", -8.0)
	else:
		hud.notice(tr("In barca ci sta uno solo, e deve essere dalla tua parte."))


func _fiume_cross() -> void:
	if crossing:
		return
	# chi resta sulla riva che lasci?
	var left_behind: Array = []
	for i in 3:
		if int(side[i]) == boat_side:
			left_behind.append(i)
	if left_behind.has(0) and left_behind.has(1):
		_fiume_fail(tr("Hai lasciato sole MAMMA e SUOCERA. Si sono tirate i capelli. Scivoli giù!"))
		return
	if left_behind.has(0) and left_behind.has(2):
		_fiume_fail(tr("Hai lasciato la MAMMA con la TORTA della suocera. L'ha buttata. Scivoli giù!"))
		return
	crossing = true
	Forme.sfx(self, "fruscio.wav", -6.0)
	var tw := create_tween()
	tw.tween_property(self, "boat_x", 1.0 - float(boat_side), 1.0)
	tw.tween_callback(_fiume_arrived)


func _fiume_arrived() -> void:
	boat_side = 1 - boat_side
	crossing = false
	hint_txt = ""
	# chi era in barca scende sulla riva d'arrivo
	if in_boat >= 0:
		side[in_boat] = boat_side
		in_boat = -1
	if int(side[0]) == 1 and int(side[1]) == 1 and int(side[2]) == 1:
		_resolve(true, "")


func _fiume_fail(msg: String) -> void:
	_resolve(false, msg)


func _fiume_hint() -> String:
	# la soluzione: mamma di la', torni, suocera di la', riporti la mamma, torta di la', torni, mamma di la'
	var s0 := []
	for i in 3:
		s0.append(int(side[i]) if int(side[i]) >= 0 else boat_side)
	var key := "%d%d%d%d%d" % [s0[0], s0[1], s0[2], boat_side, in_boat + 1]
	if in_boat >= 0:
		var bad := false
		var rest: Array = []
		for i in 3:
			if i != in_boat and s0[i] == boat_side:
				rest.append(i)
		bad = (rest.has(0) and rest.has(1)) or (rest.has(0) and rest.has(2))
		return tr("ora attraversa (SPAZIO)") if not bad else tr("fai scendere %s") % tr(PASS[in_boat])
	match key.substr(0, 4):
		"0000":
			return tr("carica la MAMMA (A)")
		"1001":
			return tr("torna indietro da solo (SPAZIO)")
		"1000":
			return tr("carica la SUOCERA (S)")
		"1101":
			return tr("riporta indietro la MAMMA (A)")
		"0100":
			return tr("carica la TORTA (D)")
		"0111":
			return tr("torna indietro da solo (SPAZIO)")
		"0110":
			return tr("carica la MAMMA (A)")
		"1110", "1111":
			return tr("ci sei quasi: attraversa")
	return tr("attento a chi lasci da solo con chi")


# ------------------------------------------------------------ ciclo

func _update_level(delta: float, diff: float) -> void:
	match phase:
		"riddle":
			r_timer -= delta
			if r_timer <= 0.0:
				_resolve(false, tr("TEMPO SCADUTO! Scivoli giù..."))
		"feedback":
			phase_t -= delta
			if phase_t <= 0.0:
				_next_step()
		"climb":
			phase_t -= delta
			var k := 1.0 - clampf(phase_t / CLIMB_TIME, 0.0, 1.0)
			var e := k * k * (3.0 - 2.0 * k)
			cam.transform = cam_from.interpolate_with(cam_to, e)
			cam.position.y += sin(k * PI) * (1.2 if not fall else -0.6)
			if phase_t <= 0.0:
				cam.transform = cam_to
				_new_riddle()
	_update_sun()
	hud.set_stress(maxf(ansia / 100.0, clampf(1.0 - (level_time - t_play) / 40.0, 0.0, 1.0) * 0.6))


func _update_sun() -> void:
	# il sole scende col tempo: mattina -> tramonto -> sera
	var k := clampf(t_play / level_time, 0.0, 1.0)
	sun.rotation_degrees = Vector3(lerpf(-55.0, -2.0, k), 200.0, 0)
	sun.light_energy = lerpf(1.5, 0.35, k * k)
	sun.light_color = Color(1.0, 0.95, 0.85).lerp(Color(1.0, 0.45, 0.2), k)
	if sky_mat != null:
		sky_mat.sky_top_color = Color(0.35, 0.55, 0.85).lerp(Color(0.12, 0.1, 0.3), k)
		sky_mat.sky_horizon_color = Color(1.0, 0.85, 0.65).lerp(Color(1.0, 0.4, 0.2), k)


func _time_up() -> void:
	_finish(false, "Il sole è tramontato.\nIn Purgatorio, di notte, non si sale.\nLa mamma: \"Te l'avevo detto di partire presto.\"")


func _on_mom_bad(_timeout: bool) -> void:
	sbagli += 1


func _animate(delta: float) -> void:
	if _angel_props_pending:
		_angel_props()
	# le ali respirano appena (l'angelo resta fermo coi piedi sulla cornice)
	for i in wings.size():
		var sx := -1.0 if i == 0 else 1.0
		wings[i].rotation_degrees = Vector3(sin(t * 1.3) * 3.0, sin(t * 1.3) * 5.0 * sx, sin(t * 1.3 + 0.4) * 2.0 * sx)
	if phase == "top":
		phase_t -= delta
		var k := 1.0 - clampf(phase_t / 3.0, 0.0, 1.0)
		var e := k * k * (3.0 - 2.0 * k)
		cam.transform = cam_from.interpolate_with(cam_to, e)
		if phase_t <= 0.0 and state != S.OVER:
			var d := Commedia.carica()
			d["lumini"] = lumini
			d["p_rimaste"] = mini(errori, 5)
			d["sbagli"] = sbagli
			Commedia.salva(d)
			var extra := tr("Errori sulla montagna: %d") % errori
			if errori > 0:
				extra += "\n" + tr("Ogni errore lascia un'ombra: in Paradiso peserà (ti muoverai più lento).")
			_finish(true, tr(win_text) + "\n\n" + extra)
