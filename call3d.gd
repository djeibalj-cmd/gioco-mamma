extends "res://livello_base.gd"
# LIVELLO 8: LA CALL DI LAVORO (prima persona, alla scrivania in camera, smart working)
# Sul portatile c'e' la riunione col capo; sul telefono, ovviamente, la mamma.
#   M        accendi / spegni il microfono
#   1 2 3    rispondi al capo      (solo col microfono ACCESO, sennò non ti sente)
#   I O P    rispondi alla mamma   (solo col microfono SPENTO, sennò la sentono tutti)
# Se la mamma parla mentre il microfono e' acceso, in call si sente tutto.
# Barra delle FIGURACCE piena: licenziato in diretta.

const Pub := preload("res://pub_asset.gd")
const EYE := Vector3(0.0, 1.13, 0.02)


class Schermo extends Control:
	# la videochiamata disegnata sul portatile: 6 riquadri, barra degli strumenti, chat
	var t := 0.0
	var muted := true
	var boss_talk := false
	var me_talk := 0.0
	var mom_leak := 0.0          # la voce della mamma che passa dal tuo microfono
	var shame := 0.0
	var chat: Array = []         # [nome, testo, eta']
	var freeze := 0.0
	var hand := false
	var font_b: Font
	var font_m: Font

	func _process(delta: float) -> void:
		t += delta
		for c in chat:
			c[2] += delta
		while chat.size() > 4:
			chat.pop_front()
		queue_redraw()

	func post(who: String, txt: String) -> void:
		chat.append([who, txt, 0.0])

	func _txt(p: Vector2, s: String, fs: int, col: Color, f: Font = null, w: float = -1.0, al: int = HORIZONTAL_ALIGNMENT_LEFT) -> void:
		draw_string(f if f != null else font_m, p, tr(s), al, w, fs, col)

	func _tile(r: Rect2, name: String, speaking: bool) -> void:
		name = tr(name)
		draw_rect(Rect2(r.position + Vector2(0, r.size.y - 44), Vector2(minf(r.size.x, font_b.get_string_size(name, 0, -1, 22).x + 30), 44)), Color(0, 0, 0, 0.55))
		_txt(r.position + Vector2(14, r.size.y - 14), name, 22, Color.WHITE, font_b)
		if speaking:
			draw_rect(r, Color(0.3, 0.95, 0.45), false, 6.0)

	func _face(c: Vector2, s: float, skin: Color, mouth: float, bald: bool, glasses: bool, hair: Color) -> void:
		draw_circle(c + Vector2(0, 150) * s, 120 * s, Color(0.2, 0.22, 0.3))
		draw_circle(c, 78 * s, skin)
		if not bald:
			draw_circle(c + Vector2(0, -30) * s, 74 * s, hair)
			draw_circle(c + Vector2(0, 6) * s, 70 * s, skin)
		else:
			draw_arc(c, 79 * s, PI * 0.95, PI * 1.25, 12, hair, 9 * s)
			draw_arc(c, 79 * s, PI * 1.75, PI * 2.05, 12, hair, 9 * s)
		for sx in [-1.0, 1.0]:
			var e := c + Vector2(sx * 27, -8) * s
			draw_circle(e, 7 * s, Color(0.1, 0.08, 0.08))
			if glasses:
				draw_arc(e, 20 * s, 0, TAU, 24, Color(0.08, 0.08, 0.08), 5 * s)
		draw_rect(Rect2(c + Vector2(-22, 30) * s, Vector2(44, 6 + 22 * mouth) * s), Color(0.45, 0.12, 0.12))

	func _draw() -> void:
		var W := size.x
		var H := size.y
		draw_rect(Rect2(0, 0, W, H), Color(0.11, 0.115, 0.13))
		# barra in alto
		draw_rect(Rect2(0, 0, W, 64), Color(0.07, 0.075, 0.09))
		_txt(Vector2(24, 42), "Riunione settimanale di allineamento sulla sinergia", 26, Color(0.92, 0.92, 0.95), font_b)
		var secs := 6432 + int(t)
		draw_circle(Vector2(W - 272, 34), 9, Color(1.0, 0.3, 0.3, 0.6 + 0.4 * sin(t * 4.0)))
		_txt(Vector2(W - 255, 42), "REC  %02d:%02d:%02d" % [secs / 3600, (secs / 60) % 60, secs % 60], 24, Color(1.0, 0.35, 0.35), font_b)
		var gw := (W - 48) / 3.0
		var gh := (H - 64 - 110 - 36) / 2.0
		var rects: Array[Rect2] = []
		for j in 2:
			for i in 3:
				rects.append(Rect2(12 + i * (gw + 12), 76 + j * (gh + 12), gw, gh))
		# 1. il capo: libreria comprata a metro, occhiali, pelato
		var r := rects[0]
		draw_rect(r, Color(0.32, 0.22, 0.15))
		for k in 3:
			var sy := r.position.y + 40 + k * 78
			draw_rect(Rect2(r.position.x, sy + 58, r.size.x, 10), Color(0.2, 0.13, 0.08))
			for b in 18:
				var bc: Color = [Color(0.6, 0.15, 0.12), Color(0.15, 0.3, 0.5), Color(0.75, 0.6, 0.25), Color(0.2, 0.45, 0.25)][(b + k) % 4]
				draw_rect(Rect2(r.position.x + 8 + b * 22, sy + 8 + (b % 3) * 4, 18, 50 - (b % 3) * 4), bc)
		var bm := absf(sin(t * 13.0)) * 0.9 if boss_talk else 0.05
		_face(r.position + Vector2(r.size.x / 2, r.size.y * 0.5), 1.05, Color(0.95, 0.75, 0.62), bm, true, true, Color(0.35, 0.3, 0.28))
		_tile(r, "Dott. Capone (CAPO)", boss_talk)
		# 2. Gianni: cam spenta da 3 mesi
		r = rects[1]
		draw_rect(r, Color(0.05, 0.05, 0.06))
		draw_circle(r.get_center() + Vector2(0, -16), 58, Color(0.45, 0.3, 0.7))
		_txt(r.get_center() + Vector2(-20, 4), "G", 56, Color.WHITE, font_b)
		_txt(r.position + Vector2(0, r.size.y - 64), "cam spenta da 3 mesi", 20, Color(1, 1, 1, 0.5), font_m, r.size.x, HORIZONTAL_ALIGNMENT_CENTER)
		if hand:
			var hp := r.position + Vector2(r.size.x - 60, 46)
			draw_rect(Rect2(hp + Vector2(-16, -4), Vector2(32, 30)), Color(1, 0.8, 0.3))
			for fi in 4:
				draw_rect(Rect2(hp + Vector2(-16 + fi * 8.5, -26 + absf(fi - 1.5) * 4.0), Vector2(7, 26)), Color(1, 0.8, 0.3))
			draw_rect(Rect2(hp + Vector2(16, 0), Vector2(10, 7)), Color(1, 0.8, 0.3))
		_tile(r, "Gianni", false)
		# 3. Sara: sfondo virtuale della spiaggia, con i bordi che "mangiano" la testa
		r = rects[2]
		draw_rect(r, Color(0.45, 0.75, 0.98))
		draw_rect(Rect2(r.position + Vector2(0, r.size.y * 0.62), Vector2(r.size.x, r.size.y * 0.38)), Color(0.95, 0.85, 0.55))
		draw_rect(Rect2(r.position + Vector2(0, r.size.y * 0.55), Vector2(r.size.x, r.size.y * 0.08)), Color(0.15, 0.55, 0.8))
		draw_circle(r.position + Vector2(r.size.x - 70, 60), 32, Color(1, 0.95, 0.5))
		draw_line(r.position + Vector2(50, r.size.y * 0.65), r.position + Vector2(70, 70), Color(0.45, 0.3, 0.15), 10)
		for a in 5:
			var ang := -2.6 + a * 0.55
			draw_line(r.position + Vector2(70, 70), r.position + Vector2(70, 70) + Vector2(cos(ang), sin(ang)) * 60, Color(0.15, 0.55, 0.2), 9)
		var jit := Vector2(sin(t * 7.0) * 4.0, 0)
		_face(r.position + Vector2(r.size.x / 2, r.size.y * 0.5) + jit, 0.95, Color(0.85, 0.62, 0.5), 0.05, false, false, Color(0.55, 0.3, 0.12))
		for k in 7:
			draw_rect(Rect2(r.position + Vector2(r.size.x / 2 - 90 + k * 26 + sin(t * 9.0 + k) * 6, r.size.y * 0.5 - 95), Vector2(22, 18)), Color(0.45, 0.75, 0.98))
		_tile(r, "Sara (e' in ufficio, giura)", false)
		# 4. lo stagista: connessione instabile, immagine congelata a quadrettoni
		r = rects[3]
		var blk := 24.0
		var fz := freeze > 0.0
		for yy in int(r.size.y / blk):
			for xx in int(r.size.x / blk):
				var h := fposmod(sin(xx * 12.9 + yy * 78.2 + (0.0 if fz else floor(t * 2.0))) * 43758.5, 1.0)
				var cc := Color(0.55, 0.5, 0.45).lerp(Color(0.85, 0.7, 0.6), h)
				var dc := Vector2(xx * blk + blk / 2 - r.size.x / 2, yy * blk + blk / 2 - r.size.y * 0.45).length()
				if dc > 80:
					cc = Color(0.25, 0.28, 0.32).lerp(Color(0.35, 0.38, 0.45), h)
				draw_rect(Rect2(r.position + Vector2(xx * blk, yy * blk), Vector2(blk, blk)), cc)
		_txt(r.position + Vector2(0, 50), "connessione instabile", 20, Color(1, 0.85, 0.3), font_b, r.size.x, HORIZONTAL_ALIGNMENT_CENTER)
		_tile(r, "Stagista (non retribuito)", false)
		# 5. Marco: e' in macchina, si vede il tettuccio
		r = rects[4]
		draw_rect(r, Color(0.2, 0.2, 0.22))
		draw_rect(Rect2(r.position + Vector2(0, 0), Vector2(r.size.x, 70)), Color(0.55, 0.7, 0.85))
		draw_rect(Rect2(r.position + Vector2(0, 50 + sin(t * 3.0) * 4), Vector2(r.size.x, 40)), Color(0.15, 0.15, 0.17))
		_face(r.position + Vector2(r.size.x / 2 + sin(t * 2.0) * 10, r.size.y * 0.55), 0.9, Color(0.8, 0.6, 0.45), 0.05, false, true, Color(0.1, 0.08, 0.06))
		draw_line(r.position + Vector2(r.size.x * 0.25, r.size.y * 0.2), r.position + Vector2(r.size.x * 0.75, r.size.y), Color(0.1, 0.1, 0.1), 16)
		_tile(r, "Marco (sta guidando)", false)
		# 6. tu
		r = rects[5]
		draw_rect(r, Color(0.36, 0.32, 0.3))
		draw_rect(Rect2(r.position + Vector2(20, 20), Vector2(120, 90)), Color(0.75, 0.88, 1.0))
		var mm := absf(sin(t * 15.0)) * me_talk
		_face(r.position + Vector2(r.size.x / 2, r.size.y * 0.52), 1.0, Color(0.9, 0.7, 0.58), mm, false, false, Color(0.16, 0.1, 0.06))
		draw_arc(r.position + Vector2(r.size.x / 2, r.size.y * 0.52), 90, PI * 1.1, PI * 1.9, 20, Color(0.1, 0.1, 0.1), 10)
		for sx in [-1.0, 1.0]:
			draw_circle(r.position + Vector2(r.size.x / 2 + sx * 86, r.size.y * 0.52), 20, Color(0.1, 0.1, 0.1))
		_tile(r, "Tu", me_talk > 0.1 and not muted)
		_mic_icon(r.position + Vector2(r.size.x - 40, 36), muted, 1.0)
		if mom_leak > 0.05:
			draw_rect(r, Color(1, 0.25, 0.25, 0.5 + 0.5 * sin(t * 12.0)), false, 8.0)
			_txt(r.position + Vector2(0, r.size.y * 0.2), "SI SENTE TUA MADRE", 24, Color(1, 0.3, 0.3), font_b, r.size.x, HORIZONTAL_ALIGNMENT_CENTER)
		# barra degli strumenti
		var ty := H - 110
		draw_rect(Rect2(0, ty, W, 110), Color(0.07, 0.075, 0.09))
		var cx := W / 2.0
		var mic_c := Vector2(cx - 150, ty + 55)
		draw_circle(mic_c, 38, Color(0.85, 0.2, 0.2) if muted else Color(0.25, 0.28, 0.33))
		_mic_icon(mic_c, muted, 1.4)
		draw_circle(Vector2(cx - 50, ty + 55), 38, Color(0.25, 0.28, 0.33))
		draw_rect(Rect2(Vector2(cx - 72, ty + 42), Vector2(32, 26)), Color.WHITE)
		draw_colored_polygon(PackedVector2Array([Vector2(cx - 40, ty + 50), Vector2(cx - 28, ty + 42), Vector2(cx - 28, ty + 68), Vector2(cx - 40, ty + 60)]), Color.WHITE)
		draw_circle(Vector2(cx + 50, ty + 55), 38, Color(0.25, 0.28, 0.33))
		draw_arc(Vector2(cx + 50, ty + 55), 16, 0, TAU, 24, Color.WHITE, 3)
		draw_arc(Vector2(cx + 50, ty + 57), 8, 0.3, PI - 0.3, 10, Color.WHITE, 3)
		draw_rect(Rect2(Vector2(cx + 110, ty + 22), Vector2(150, 66)), Color(0.85, 0.2, 0.2))
		_txt(Vector2(cx + 110, ty + 66), "LEAVE" if TranslationServer.get_locale().begins_with("en") else "ESCI", 28, Color.WHITE, font_b, 150, HORIZONTAL_ALIGNMENT_CENTER)
		_txt(Vector2(24, ty + 66), "[M] microfono", 22, Color(1, 1, 1, 0.55), font_m)
		# chat
		for i in chat.size():
			var c: Array = chat[i]
			var a := clampf(1.0 - (float(c[2]) - 5.0) / 1.0, 0.0, 1.0)
			if a <= 0.0:
				continue
			var y := ty - 30 - (chat.size() - 1 - i) * 46
			var msg := "%s: %s" % [c[0], c[1]]
			var tw := font_m.get_string_size(msg, 0, -1, 22).x
			draw_rect(Rect2(Vector2(W - tw - 48, y - 30), Vector2(tw + 28, 40)), Color(0.05, 0.05, 0.07, 0.85 * a))
			_txt(Vector2(W - tw - 34, y - 2), msg, 22, Color(1, 1, 1, a), font_m)
		# flash rosso della figuraccia
		if shame > 0.0:
			draw_rect(Rect2(0, 0, W, H), Color(1, 0.1, 0.1, shame * 0.25))

	func _mic_icon(c: Vector2, off: bool, s: float) -> void:
		draw_rect(Rect2(c + Vector2(-7, -18) * s, Vector2(14, 24) * s), Color.WHITE)
		draw_circle(c + Vector2(0, -18) * s, 7 * s, Color.WHITE)
		draw_circle(c + Vector2(0, 6) * s, 7 * s, Color.WHITE)
		draw_arc(c + Vector2(0, 2) * s, 13 * s, 0.1, PI - 0.1, 12, Color.WHITE, 3 * s)
		draw_line(c + Vector2(0, 15) * s, c + Vector2(0, 22) * s, Color.WHITE, 3 * s)
		if off:
			draw_line(c + Vector2(-16, -22) * s, c + Vector2(16, 22) * s, Color(1, 0.3, 0.3), 5 * s)


class MicPill extends Control:
	var muted := true
	var t := 0.0
	var font_b: Font

	func _process(delta: float) -> void:
		t += delta
		queue_redraw()

	func _draw() -> void:
		var txt := tr("MICROFONO SPENTO") if muted else tr("MICROFONO ACCESO")
		var col := Color(0.85, 0.2, 0.22) if muted else Color(0.2, 0.75, 0.35)
		var fs := 24
		var w := font_b.get_string_size(txt, 0, -1, fs).x + 110
		var r := Rect2(Vector2(640 - w / 2.0, 26), Vector2(w, 52))
		var sb := StyleBoxFlat.new()
		sb.bg_color = col
		sb.set_corner_radius_all(26)
		sb.border_color = Color(1, 1, 1, 0.25 + (0.0 if muted else 0.25 * absf(sin(t * 4.0))))
		sb.set_border_width_all(3)
		sb.shadow_color = Color(0, 0, 0, 0.4)
		sb.shadow_size = 8
		draw_style_box(sb, r)
		# tasto M
		var kr := Rect2(r.position + Vector2(10, 8), Vector2(36, 36))
		var kb := StyleBoxFlat.new()
		kb.bg_color = Color(0.95, 0.95, 0.95)
		kb.set_corner_radius_all(8)
		draw_style_box(kb, kr)
		draw_string(font_b, kr.position + Vector2(7, 28), "M", HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color(0.1, 0.1, 0.1))
		draw_string(font_b, r.position + Vector2(60, 35), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color.WHITE)


var cam: Camera3D
var screen: Schermo
var pill: MicPill
var screen_vp: SubViewport
var muted := true
var shame := 0.0
var boss_waiting := false
var boss_timer := 0.0
var boss_limit := 7.0
var boss_gap := 3.0
var boss_cur: Dictionary = {}
var boss_order: Array = []
var boss_deck: Array = []
var boss_talk_t := 0.0
var flavor_t := 6.0
var flavor_deck: Array = []
var phone_glow: MeshInstance3D
var phone_mat: StandardMaterial3D
var cam_led: StandardMaterial3D
var shake := 0.0

const BOSS_Q := [
	{"q": "Allora, a che punto siamo col progetto?", "a": ["Siamo in linea con le tempistiche", "Quale progetto?", "Il progetto e' morto, come lo zio Gino"], "good": 0},
	{"q": "Facciamo un passo indietro per andare avanti?", "a": ["Assolutamente, facciamo sinergia", "Cosi' torniamo dove eravamo", "Io vado avanti e basta"], "good": 0},
	{"q": "Ti fermi stasera? Ovviamente non pagato.", "a": ["Con piacere, e' un'opportunita'", "No.", "Pagami in buoni pasto"], "good": 0},
	{"q": "Siamo una famiglia, lo sai vero?", "a": ["Certo, una grande famiglia", "La mia mi chiama ogni 5 minuti", "Allora mi lasci l'eredita'?"], "good": 0},
	{"q": "Hai letto la mia mail delle 23:47?", "a": ["Si', appena arrivata", "Dormivo, come un essere umano", "L'ho segnata come spam"], "good": 0},
	{"q": "Facciamo un brainstorming veloce? Due ore.", "a": ["Ottima idea, ci sono", "Poteva essere una mail", "Ho un funerale"], "good": 0},
	{"q": "Chi ha mangiato il mio yogurt in ufficio?", "a": ["Io lavoro da casa, capo", "Gianni, sicuro", "Era scaduto, ti ho salvato"], "good": 0},
	{"q": "Dobbiamo fare di piu' con meno. Idee?", "a": ["Ottimizziamo i processi", "Licenziamo il capo", "Facciamo meno"], "good": 0},
	{"q": "Sei 'online' ma non rispondi in chat...", "a": ["Stavo chiudendo un task", "Ero in bagno", "Il mouse si muove da solo"], "good": 0},
	{"q": "L'aumento? Ne riparliamo nel 2035.", "a": ["Perfetto, me lo segno", "Nel 2035 sarò morto", "Allora lavoro nel 2035"], "good": 0},
	{"q": "Mi vedete? Mi sentite? Vedete il mio schermo?", "a": ["Si', tutto perfetto", "Vediamo solo la tua fronte", "Vediamo le tue mail private"], "good": 0},
	{"q": "Come ti vedi tra cinque anni?", "a": ["Qui, a crescere con voi", "In burnout", "Al posto tuo"], "good": 0},
]

const FLAVOR := [
	["Gianni", "scusate ero mutato"],
	["Stagista", "mi sentite? mi sentite? mi sentite?"],
	["Sara", "torno subito, suonano (non e' vero)"],
	["Marco", "sono in galleria, vi richiamo"],
	["Gianni", "alzo la mano (dal 2023)"],
	["Capo", "ottimo, allineiamoci offline"],
	["Sara", "chi ha lasciato il microfono acceso? si sente uno sciacquone"],
	["Stagista", "posso andare in pausa pranzo? sono le 16"],
	["Capo", "ricordo a tutti che il venerdi' siamo una famiglia"],
	["Marco", "ho appena preso un autovelox in call"],
]


func _init() -> void:
	level_num = 8
	level_name = "LA CALL DI LAVORO"
	level_time = 70.0
	next_scene = "res://patente3d.tscn"
	music_file = "musica_call.ogg"
	music_db = -15.0
	q_slow = 7.0
	q_fast = 4.2
	gap_min = 2.4
	gap_max = 4.0
	risposte_numeri = false      # qui 1 / 2 / 3 rispondono al capo
	intro_text = "Riunione col capo, quattordici persone collegate. E la mamma chiama.\n\nM    accendi / spegni il microfono\n1 / 2 / 3    rispondi al capo  (col microfono ACCESO)\nI / O / P    rispondi alla mamma  (col microfono SPENTO)\n\nSe la mamma parla col microfono acceso, la sentono tutti.\nSopravvivi a 70 secondi di call."
	win_text = "Riunione finita. Poteva essere una mail.\nIl capo: \"Ottimo lavoro ragazzi,\nvenerdi' ne facciamo un'altra. Di tre ore.\""
	ansia_lose_text = "La mamma ha trovato il link ed e' entrata in call.\nHa chiesto al capo se ti da' da mangiare.\nIl capo ha detto di no."
	mom_questions = [
		{"q": "Sei in riunione? Ti vedo online!", "a": ["Sì mamma, sono mutato", "No, sto giocando", "Sei tu in riunione?"], "good": 0},
		{"q": "Chi è quel pelato? È il tuo capo? Digli che sei bravo.", "a": ["Glielo dico dopo, mamma", "Diglielo tu", "È un pelato a caso"], "good": 0},
		{"q": "Ti sei messo i pantaloni? L'altra volta eri in mutande.", "a": ["Pantaloni eleganti, mamma", "Solo la camicia", "Tanto nessuno guarda sotto"], "good": 0},
		{"q": "Il figlio della Gina lavora in banca, mica in pigiama.", "a": ["Anche io lavoro, mamma", "Lui in banca, io in pigiama: chi vince?", "La banca la rapino"], "good": 0},
		{"q": "Hai mangiato? Lavorare a stomaco vuoto fa male!", "a": ["Ho pranzato alla scrivania", "Ho bevuto sette caffè", "Mangio dopo la call"], "good": 0},
		{"q": "Fammi parlare col capo, ci penso io.", "a": ["Mamma, no, ti prego", "Ok, ti passo il link", "È lui che vuole parlarti"], "good": 0},
		{"q": "Ti pagano almeno i contributi?", "a": ["Sì, tutto regolare", "Cosa sono i contributi?", "Mi pagano in visibilità"], "good": 0},
		{"q": "Perché lavori se il capo ti paga così poco?", "a": ["Per fare esperienza, mamma", "Per l'ansia, mamma", "Perché mi hai cresciuto così"], "good": 0},
		{"q": "Ti ho visto in videochiamata: sei pallido. Prendi il sole?", "a": ["Esco dopo, promesso", "Il sole è un mito", "Prendo la luce del monitor"], "good": 0},
	]


# ------------------------------------------------------------ scena

func _build_level() -> void:
	var env := make_env({"ambient_light_energy": 0.26, "fog_enabled": false, "tonemap_exposure": 1.05, "adjustment_contrast": 1.12}, {
		"sky_top_color": Color(0.5, 0.65, 0.9), "sky_horizon_color": Color(0.85, 0.88, 0.95),
		"ground_bottom_color": Color(0.3, 0.3, 0.3), "ground_horizon_color": Color(0.7, 0.7, 0.72)})
	var wall := Forme.mat("camera_muro", "parati_casa", {"uv1_triplanar": true, "uv1_scale": Vector3(0.6, 0.6, 0.6), "albedo_color": Color(0.85, 0.92, 0.95)})
	var floor_m: Material = Forme.mat("camera_pavimento", "rovere", {"uv1_scale": Vector3(3, 3, 3)})
	# parquet vero (Poly Haven, CC0, vedi CREDITI_ASSET.md): se manca resta quello di prima
	var pq := Pub.mat_ph("oak_wood_planks", {"uv1_scale": Vector3(2, 2, 1), "albedo_color": Color(1.0, 0.95, 0.9)}, Pub.CC0)
	if pq != null:
		floor_m = pq
	var desk := Forme.mat("scrivania", "rovere", {"uv1_triplanar": true, "uv1_scale": Vector3(1.5, 1.5, 1.5), "albedo_color": Color(0.95, 0.9, 0.85), "roughness": 0.4, "clearcoat_enabled": true, "clearcoat": 0.3})
	# alluminio anodizzato sabbiato (come i portatili veri): grigio uniforme, opaco, grana finissima, riflesso morbido
	var alu := Forme.mat("alluminio_opaco", "alluminio_opaco", {"albedo_color": Color(0.54, 0.55, 0.57), "metallic": 1.0, "uv1_triplanar": true, "uv1_scale": Vector3(9, 9, 9),
		"normal_scale": 0.35, "metallic_specular": 0.4})
	var black := Forme.mat("nero_lucido", "", {"albedo_color": Color(0.02, 0.02, 0.025), "roughness": 0.15})
	var keys_m := Forme.mat("tasti", "plastica_auto", {"albedo_color": Color(0.1, 0.1, 0.11), "roughness": 0.55, "uv1_triplanar": true, "uv1_scale": Vector3(30, 30, 30)})
	var white_m := Forme.mat("vernice_bianca", "intonaco", {"albedo_color": Color(0.95, 0.95, 0.93), "uv1_triplanar": true, "uv1_scale": Vector3(2, 2, 2)})
	var metal := Forme.mat("metallo_nero", "", {"albedo_color": Color(0.08, 0.08, 0.09), "metallic": 1.0, "roughness": 0.35})
	Forme.mi(self, Forme.plane(8, 8), floor_m, Vector3(0, 0, -1))
	Forme.mi(self, Forme.box(8, 3.2, 0.2), wall, Vector3(0, 1.6, -1.35))
	Forme.mi(self, Forme.box(0.2, 3.2, 8), wall, Vector3(-2.2, 1.6, -1))
	Forme.mi(self, Forme.box(0.2, 3.2, 8), wall, Vector3(2.4, 1.6, -1))
	Forme.mi(self, Forme.box(8, 0.2, 8), white_m, Vector3(0, 3.1, -1))
	# battiscopa
	Forme.mi(self, Forme.rbox(8, 0.1, 0.03, 0.008), white_m, Vector3(0, 0.05, -1.24))
	Forme.mi(self, Forme.rbox(0.03, 0.1, 8, 0.008), white_m, Vector3(-2.09, 0.05, -1))
	# scrivania: piano spesso con gambe di metallo e tappetino di feltro
	Forme.mi(self, Forme.rbox(1.6, 0.04, 0.8, 0.012, 3), desk, Vector3(0, 0.75, -0.55))
	for sx in [-0.74, 0.74]:
		for sz in [-0.88, -0.22]:
			Forme.mi(self, Forme.rbox(0.04, 0.73, 0.04, 0.012), metal, Vector3(sx, 0.365, sz))
	var felt := Forme.mat("feltro", "", {"albedo_color": Color(0.16, 0.17, 0.19), "roughness": 0.95})
	Forme.mi(self, Forme.rbox(0.9, 0.004, 0.42, 0.01), felt, Vector3(0, 0.772, -0.5))
	# portatile: scocca arrotondata, tasti veri, touchpad, cerniera, webcam
	var lap := Node3D.new()
	lap.position = Vector3(0, 0.774, -0.55)
	add_child(lap)
	Forme.mi(lap, Forme.rbox(0.5, 0.016, 0.34, 0.008, 3), alu, Vector3(0, 0.008, 0))
	Forme.mi(lap, Forme.rbox(0.45, 0.004, 0.155, 0.003), black, Vector3(0, 0.015, -0.045))
	var key := Forme.rbox(0.025, 0.006, 0.024, 0.004, 2)
	for row in 5:
		for col in 15:
			if row == 4 and col > 3 and col < 10:
				continue
			Forme.mi(lap, key, keys_m, Vector3(-0.205 + float(col) * 0.0293, 0.018, -0.11 + float(row) * 0.0285), Vector3.ZERO, Vector3.ONE, false)
	Forme.mi(lap, Forme.rbox(0.17, 0.006, 0.024, 0.004), keys_m, Vector3(0.0, 0.018, 0.004), Vector3.ZERO, Vector3.ONE, false)
	Forme.mi(lap, Forme.rbox(0.14, 0.002, 0.085, 0.006), Forme.mat("touchpad", "alluminio_opaco", {"albedo_color": Color(0.5, 0.51, 0.53), "metallic": 1.0, "uv1_triplanar": true, "uv1_scale": Vector3(14, 14, 14), "normal_scale": 0.15}), Vector3(0, 0.0165, 0.1))
	Forme.mi(lap, Forme.cyl(0.006, 0.006, 0.4, 12), alu, Vector3(0, 0.016, -0.168), Vector3(0, 0, 90))
	var lid := Node3D.new()
	lid.position = Vector3(0, 0.018, -0.17)
	lid.rotation_degrees = Vector3(14, 0, 0)
	lap.add_child(lid)
	Forme.mi(lid, Forme.rbox(0.5, 0.33, 0.008, 0.008, 3), alu, Vector3(0, 0.165, -0.004))
	Forme.mi(lid, Forme.rbox(0.488, 0.318, 0.002, 0.006), black, Vector3(0, 0.165, 0.001))
	Forme.mi(lid, Forme.cyl(0.003, 0.003, 0.002, 12), Forme.mat("vetro_webcam", "", {"albedo_color": Color(0.05, 0.05, 0.1), "metallic": 0.8, "roughness": 0.05}), Vector3(0, 0.318, 0.0025), Vector3(90, 0, 0), Vector3.ONE, false)
	cam_led = Forme.mat("led_webcam", "", {"albedo_color": Color(0.1, 0.9, 0.2), "emission_enabled": true, "emission": Color(0.2, 1.0, 0.3), "emission_energy_multiplier": 2.0})
	Forme.mi(lid, Forme.sphere(0.0015, 6), cam_led, Vector3(0.012, 0.318, 0.0025), Vector3.ZERO, Vector3.ONE, false)
	# lo schermo: la videochiamata disegnata in una SubViewport
	screen_vp = SubViewport.new()
	screen_vp.size = Vector2i(1280, 800)
	screen_vp.transparent_bg = false
	screen_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(screen_vp)
	screen = Schermo.new()
	screen.size = Vector2(1280, 800)
	screen.font_b = load("res://assets/font/Poppins-Bold.ttf")
	screen.font_m = load("res://assets/font/Poppins-Medium.ttf")
	screen_vp.add_child(screen)
	var sm := StandardMaterial3D.new()
	sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm.albedo_texture = screen_vp.get_texture()
	sm.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	Forme.mi(lid, Forme.quad(0.46, 0.2875), sm, Vector3(0, 0.168, 0.0025), Vector3.ZERO, Vector3.ONE, false)
	var glow := OmniLight3D.new()
	glow.position = Vector3(0, 0.2, 0.4)
	Forme.put(glow, {"light_color": Color(0.7, 0.8, 1.0), "light_energy": 0.22, "omni_range": 1.2, "shadow_enabled": false, "light_specular": 0.15})
	lid.add_child(glow)
	# telefono sul tavolo: e' la mamma
	var ph := Node3D.new()
	ph.position = Vector3(0.42, 0.776, -0.32)
	ph.rotation_degrees = Vector3(0, -18, 0)
	add_child(ph)
	Forme.mi(ph, Forme.rbox(0.075, 0.009, 0.155, 0.008, 3), black)
	phone_mat = Forme.mat("schermo_tel_mamma", "", {"albedo_color": Color(0.15, 0.7, 0.35), "emission_enabled": true, "emission": Color(0.2, 0.9, 0.4), "emission_energy_multiplier": 1.2})
	phone_glow = Forme.mi(ph, Forme.rbox(0.068, 0.001, 0.145, 0.006), phone_mat, Vector3(0, 0.0048, 0))
	var pl := Label3D.new()
	Forme.put(pl, {"text": "MAMMA", "font_size": 30, "pixel_size": 0.0007, "modulate": Color.WHITE, "outline_size": 0, "shaded": false})
	pl.rotation_degrees = Vector3(-90, 0, 0)
	pl.position = Vector3(0, 0.0065, -0.02)
	ph.add_child(pl)
	# tazza col caffe' (freddo da tre ore)
	var mug := Forme.mat("tazza", "", {"albedo_color": Color(0.95, 0.95, 0.93), "roughness": 0.2, "clearcoat_enabled": true})
	var prof := Forme.pts([[0.0, 0.0], [0.036, 0.0], [0.04, 0.004], [0.042, 0.02], [0.043, 0.1], [0.039, 0.1], [0.038, 0.012], [0.0, 0.012]])
	Forme.mi(self, Forme.lathe("tazza_call", prof, 40), mug, Vector3(-0.45, 0.77, -0.38))
	Forme.mi(self, Forme.cyl(0.038, 0.038, 0.002, 24), Forme.mat("caffe", "", {"albedo_color": Color(0.12, 0.06, 0.03), "roughness": 0.05}), Vector3(-0.45, 0.85, -0.38))
	Forme.mi(self, Forme.tube("manico_tazza", [Vector3(-0.49, 0.85, -0.38), Vector3(-0.515, 0.845, -0.38), Vector3(-0.525, 0.82, -0.38), Vector3(-0.515, 0.795, -0.38), Vector3(-0.49, 0.79, -0.38)], 0.006, 8), mug)
	var ml := Label3D.new()
	Forme.put(ml, {"text": "DIPENDENTE\nDEL MESE\n(FEB 2019)", "font_size": 22, "pixel_size": 0.0008, "modulate": Color(0.15, 0.15, 0.2), "outline_size": 0, "shaded": true})
	ml.position = Vector3(-0.45, 0.83, -0.336)
	add_child(ml)
	# quaderno con la penna, piantina grassa, lampada da scrivania, cavo del caricatore
	var nb := Forme.mat("quaderno", "cartellina", {"albedo_color": Color(0.9, 0.35, 0.3)})
	Forme.mi(self, Forme.rbox(0.16, 0.012, 0.22, 0.004), nb, Vector3(-0.52, 0.776, -0.6), Vector3(0, 12, 0))
	Forme.mi(self, Forme.cyl(0.004, 0.004, 0.14, 8), Forme.mat("penna_blu", "", {"albedo_color": Color(0.1, 0.2, 0.7), "roughness": 0.3}), Vector3(-0.5, 0.786, -0.6), Vector3(90, 30, 0))
	var vera := Pub.modello_alto("potted_plant_04", 0.17)
	if vera != null:
		vera.position = Vector3(0.6, 0.77, -0.75)
		add_child(vera)
	else:
		_succulent()
	var lamp_n := Node3D.new()
	lamp_n.position = Vector3(0.62, 0.77, -0.95)
	add_child(lamp_n)
	Forme.mi(lamp_n, Forme.lathe("base_lampada", Forme.pts([[0.0, 0.0], [0.08, 0.0], [0.08, 0.012], [0.03, 0.025], [0.0, 0.025]]), 28), metal)
	Forme.mi(lamp_n, Forme.tube("braccio_lampada", [Vector3(0, 0.02, 0), Vector3(0, 0.3, 0.05), Vector3(-0.05, 0.48, 0.06), Vector3(-0.16, 0.5, 0.1)], 0.008, 8), metal)
	Forme.mi(lamp_n, Forme.lathe("paralume", Forme.pts([[0.0, 0.08], [0.03, 0.075], [0.07, 0.0], [0.065, -0.005], [0.025, 0.065], [0.0, 0.07]]), 28), metal, Vector3(-0.18, 0.44, 0.12), Vector3(-30, 0, 25))
	Forme.mi(lamp_n, Forme.sphere(0.025, 12), Forme.mat("lampadina_calda", "", {"albedo_color": Color(1, 0.9, 0.7), "emission_enabled": true, "emission": Color(1, 0.75, 0.4), "emission_energy_multiplier": 3.0}), Vector3(-0.19, 0.43, 0.13), Vector3.ZERO, Vector3.ONE, false)
	var cable := Forme.mat("cavo_caricatore", "", {"albedo_color": Color(0.95, 0.95, 0.95), "roughness": 0.4})
	Forme.mi(self, Forme.tube("cavo_call", [Vector3(-0.25, 0.785, -0.62), Vector3(-0.35, 0.776, -0.7), Vector3(-0.55, 0.776, -0.85), Vector3(-0.78, 0.77, -0.88), Vector3(-0.82, 0.5, -0.9), Vector3(-0.85, 0.02, -1.0), Vector3(-1.0, 0.01, -1.22)], 0.0035, 6), cable)
	# parete: libreria, quadro motivazionale, post-it
	var shelf_m := Forme.mat("mensola", "rovere", {"uv1_triplanar": true, "uv1_scale": Vector3(2, 2, 2), "albedo_color": Color(1.0, 0.95, 0.9)})
	var br := RandomNumberGenerator.new()
	br.seed = 40
	for k in 2:
		var sy := 1.5 + float(k) * 0.42
		Forme.mi(self, Forme.rbox(0.9, 0.03, 0.22, 0.008), shelf_m, Vector3(0.95, sy, -1.13))
		var bx := 0.55
		while bx < 1.33:
			var bw := br.randf_range(0.025, 0.05)
			var bh := br.randf_range(0.2, 0.3)
			var bc := Color.from_hsv(br.randf(), br.randf_range(0.3, 0.7), br.randf_range(0.35, 0.8))
			var bm := Forme.mat("libro_%s" % bc.to_html(false), "cartellina", {"albedo_color": bc})
			var lean := 0.0 if br.randf() < 0.85 else 10.0
			Forme.mi(self, Forme.rbox(bw, bh, 0.17, 0.004), bm, Vector3(bx + bw * 0.5, sy + 0.015 + bh * 0.5, -1.13), Vector3(0, 0, lean))
			bx += bw + 0.003
	var frame_m := Forme.mat("cornice_nera", "", {"albedo_color": Color(0.05, 0.05, 0.05), "roughness": 0.4})
	Forme.mi(self, Forme.rbox(0.62, 0.46, 0.025, 0.008), frame_m, Vector3(-0.85, 1.75, -1.235))
	Forme.mi(self, Forme.quad(0.56, 0.4), Forme.mat("poster_motivazionale", "", {"albedo_color": Color(0.12, 0.2, 0.45), "roughness": 0.4}), Vector3(-0.85, 1.75, -1.221), Vector3.ZERO, Vector3.ONE, false)
	var pt := Label3D.new()
	Forme.put(pt, {"text": "SINERGIA\n\nDa soli si va veloci.\nIn riunione non si va da nessuna parte.", "font_size": 30, "pixel_size": 0.0011, "modulate": Color(1, 0.95, 0.85), "outline_size": 0, "shaded": true, "width": 480, "autowrap_mode": TextServer.AUTOWRAP_WORD})
	pt.position = Vector3(-0.85, 1.75, -1.219)
	add_child(pt)
	var post := Forme.mat("postit", "", {"albedo_color": Color(1.0, 0.92, 0.35), "roughness": 0.9})
	var notes := [["RICORDATI\nDI ESSERE\nMUTATO", Vector3(-0.3, 1.25, -1.24), 4.0], ["CHIAMA\nLA MAMMA\n(NO)", Vector3(0.3, 1.32, -1.24), -6.0], ["SORRIDI\nIN CAM", Vector3(0.02, 1.55, -1.24), 3.0]]
	for n in notes:
		Forme.mi(self, Forme.rbox(0.14, 0.14, 0.004, 0.002), post, n[1], Vector3(0, 0, n[2]))
		var nl := Label3D.new()
		Forme.put(nl, {"text": n[0], "font_size": 22, "pixel_size": 0.0011, "modulate": Color(0.2, 0.2, 0.5), "outline_size": 0, "shaded": true})
		nl.position = n[1] + Vector3(0, 0, 0.004)
		nl.rotation_degrees = Vector3(0, 0, n[2])
		add_child(nl)
	# finestra con la luce del pomeriggio, telaio, tende e termosifone
	var win := Forme.mat("finestra_call", "finestra_luce", {"emission_enabled": true, "emission_texture": Forme.tex("finestra_luce_a.jpg"), "emission_energy_multiplier": 1.2})
	Forme.mi(self, Forme.quad(1.0, 1.2), win, Vector3(-2.09, 1.6, -0.6), Vector3(0, 90, 0), Vector3.ONE, false)
	Forme.mi(self, Forme.rbox(0.08, 1.32, 0.06, 0.01), white_m, Vector3(-2.07, 1.6, -0.03))
	Forme.mi(self, Forme.rbox(0.08, 1.32, 0.06, 0.01), white_m, Vector3(-2.07, 1.6, -1.17))
	Forme.mi(self, Forme.rbox(0.08, 0.06, 1.2, 0.01), white_m, Vector3(-2.07, 2.24, -0.6))
	Forme.mi(self, Forme.rbox(0.2, 0.05, 1.3, 0.015), white_m, Vector3(-2.02, 0.97, -0.6))
	Forme.mi(self, Forme.rbox(0.06, 1.2, 0.05, 0.01), white_m, Vector3(-2.07, 1.6, -0.6))
	var curtain := Forme.mat("tenda", "lino", {"albedo_color": Color(0.95, 0.92, 0.85), "cull_mode": BaseMaterial3D.CULL_DISABLED, "uv1_scale": Vector3(3, 3, 3)})
	for cz in [0.15, -1.35]:
		var secs := []
		for k in 2:
			var rr := PackedVector3Array()
			var y := 0.4 + float(k) * 2.0
			for i in 15:
				var u := float(i) / 14.0
				rr.append(Vector3(-2.0 + sin(u * PI * 6.0) * 0.04, y, cz - 0.17 + u * 0.34))
			secs.append(rr)
		Forme.mi(self, Forme.loft("", secs, false, false, 0.5), curtain)
	Forme.mi(self, Forme.cyl(0.012, 0.012, 2.0, 8), metal, Vector3(-1.98, 2.42, -0.6), Vector3(90, 0, 0))
	for k in 10:
		Forme.mi(self, Forme.rbox(0.08, 0.55, 0.06, 0.02), white_m, Vector3(-2.04, 0.45, -1.0 + float(k) * 0.085))
	var sun := DirectionalLight3D.new()
	sun.transform.basis = Basis.looking_at(Vector3(0.8, -0.5, -0.3).normalized(), Vector3.UP)
	Forme.put(sun, {"light_color": Color(1.0, 0.88, 0.7), "light_energy": 0.6, "shadow_enabled": true})
	add_child(sun)
	var lamp := OmniLight3D.new()
	lamp.position = Vector3(0.42, 1.2, -0.7)
	Forme.put(lamp, {"light_color": Color(1.0, 0.78, 0.52), "light_energy": 1.1, "omni_range": 3.0, "shadow_enabled": QUALITY >= 1, "light_size": 0.08, "light_volumetric_fog_energy": 0.0})
	add_child(lamp)
	# la luce del pomeriggio che entra davvero dalla finestra: fascio caldo con ombre morbide sulla
	# scrivania e un velo di pulviscolo nell'aria (come la luce dei lampadari nel pub del livello 1)
	var win_sun := SpotLight3D.new()
	win_sun.position = Vector3(-1.95, 2.15, -0.6)     # appena dentro il vetro (il muro non ha il buco)
	add_child(win_sun)
	win_sun.look_at(Vector3(-0.3, 0.75, -0.9), Vector3.UP)
	Forme.put(win_sun, {"light_color": Color(1.0, 0.84, 0.62), "light_energy": 2.4, "spot_range": 6.0, "spot_angle": 34.0, "spot_attenuation": 0.9,
		"shadow_enabled": true, "shadow_blur": 1.2, "light_size": 0.3, "light_volumetric_fog_energy": 0.5})
	var bounce := OmniLight3D.new()
	bounce.position = Vector3(-1.2, 0.95, -0.4)
	Forme.put(bounce, {"light_color": Color(0.75, 0.82, 1.0), "light_energy": 0.35, "omni_range": 2.6, "shadow_enabled": false, "light_volumetric_fog_energy": 0.0})
	add_child(bounce)
	if QUALITY >= 1:
		Forme.put(env, {"volumetric_fog_enabled": true, "volumetric_fog_density": 0.008, "volumetric_fog_albedo": Color(1.0, 0.95, 0.88),
			"volumetric_fog_anisotropy": 0.6, "volumetric_fog_length": 8.0, "volumetric_fog_ambient_inject": 0.0})
	cam = make_camera(50.0, 30.0)
	cam.position = EYE
	add_child(cam)
	if QUALITY >= 1:
		var attr := CameraAttributesPractical.new()
		Forme.put(attr, {"dof_blur_far_enabled": true, "dof_blur_far_distance": 1.6, "dof_blur_far_transition": 1.6, "dof_blur_amount": 0.05})
		cam.attributes = attr
	cam.look_at(Vector3(0.02, 0.92, -0.62), Vector3.UP)


func _succulent() -> void:
	var pot := Forme.mat("vaso_cotto", "", {"albedo_color": Color(0.7, 0.35, 0.2), "roughness": 0.8})
	Forme.mi(self, Forme.lathe("vasetto", Forme.pts([[0.0, 0.0], [0.035, 0.0], [0.045, 0.07], [0.05, 0.075], [0.05, 0.085], [0.042, 0.085], [0.042, 0.075], [0.0, 0.075]]), 20), pot, Vector3(0.6, 0.77, -0.75))
	var succ := Forme.mat("pianta_grassa", "fogliame", {"albedo_color": Color(0.7, 0.95, 0.75), "uv1_triplanar": true, "uv1_scale": Vector3(20, 20, 20)})
	for k in 9:
		var an := TAU * float(k) / 9.0
		Forme.mi(self, Forme.capsule(0.011, 0.06), succ, Vector3(0.6 + cos(an) * 0.018, 0.865, -0.75 + sin(an) * 0.018), Vector3(sin(an) * 35.0, 0, -cos(an) * 35.0))


func _after_hud() -> void:
	hud.show_meter("FIGURACCE IN CALL", Color(1.0, 0.35, 0.3))
	hud.set_meter(0.0)
	hud.card2_name.text = "Dott. Capone (il capo)"
	hud.card2_badge.text = "DC"
	hud.card2_sub.text = "ti fa una domanda  ·  rispondi col MIC ACCESO"
	hud.show_card2(true)
	hud.clear_question2()
	var lay := CanvasLayer.new()
	lay.layer = 4
	add_child(lay)
	pill = MicPill.new()
	pill.size = Vector2(1280, 720)
	pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pill.font_b = load("res://assets/font/Poppins-Bold.ttf")
	lay.add_child(pill)


func _on_start() -> void:
	boss_gap = 2.0
	screen.post("Capo", "iniziamo, siete tutti?")


# ------------------------------------------------------------ microfono e figuracce

func _level_key(k: int) -> void:
	match k:
		KEY_M:
			muted = not muted
			Forme.sfx(self, "mic_off.wav" if muted else "mic_on.wav", -6.0)
		KEY_1, KEY_KP_1:
			_boss_answer(0)
		KEY_2, KEY_KP_2:
			_boss_answer(1)
		KEY_3, KEY_KP_3:
			_boss_answer(2)


func _answer(slot: int) -> void:
	if not waiting:
		return
	if not muted:
		# hai risposto alla mamma col microfono acceso: l'hanno sentito tutti
		var said := str(cur_q["a"][order[slot]])
		_shame(22.0, "\"%s\"" % said)
		screen.post(["Sara", "Gianni", "Stagista", "Marco"][rng.randi() % 4], ["ahahah", "ciao mamma!", "tutto bene a casa?", "ti sei scordato il mute", "salutaci la signora"][rng.randi() % 5])
		screen.me_talk = 1.0
	super._answer(slot)


func _shame(v: float, said: String = "") -> void:
	shame = clampf(shame + v, 0.0, 100.0)
	hud.set_meter(shame)
	screen.shame = 1.0
	shake = 1.0
	Forme.sfx(self, "sbagliato.wav", -6.0, 0.8)
	if said != "":
		hud.say("Tutta la call ha sentito", said, Color(1.0, 0.6, 0.55))
	if shame >= 100.0 and state == S.PLAY:
		_finish(false, "Il capo ti ha licenziato in diretta,\ndavanti a quattordici persone.\nLa mamma: \"Meglio, tanto ti sfruttavano.\"")


func _boss_next() -> Dictionary:
	if boss_deck.is_empty():
		boss_deck = BOSS_Q.duplicate()
		boss_deck.shuffle()
	return boss_deck.pop_back()


func _boss_ask(diff: float) -> void:
	boss_cur = _boss_next()
	boss_order = [0, 1, 2]
	boss_order.shuffle()
	var answers: Array = []
	for i in 3:
		answers.append(boss_cur["a"][boss_order[i]])
	hud.show_question2(str(boss_cur["q"]), answers)
	boss_limit = lerpf(6.5, 4.0, diff)
	boss_timer = boss_limit
	boss_waiting = true
	boss_talk_t = 2.2
	Forme.sfx(self, "capo_parla_%d.wav" % rng.randi_range(1, 3), -4.0)


func _boss_answer(slot: int) -> void:
	if not boss_waiting:
		return
	if muted:
		hud.notice("SEI MUTATO!")
		hud.say("Capo", "Ti sei mutato. Sei mutato! SEI MUTATO!", Color(0.7, 0.85, 1.0))
		boss_talk_t = 1.5
		_shame(5.0)
		return
	boss_waiting = false
	var good := int(boss_order[slot]) == int(boss_cur["good"])
	hud.mark_answer2(slot, good)
	screen.me_talk = 1.0
	if good:
		Forme.sfx(self, "giusto.wav", -8.0, 0.9)
		hud.say("Capo", ["Ottimo, allineati.", "Mi piace questa proattivita'.", "Questo e' lo spirito, ragazzi.", "Bravo. Niente aumento, pero'."][rng.randi() % 4], Color(0.7, 0.85, 1.0))
		shame = maxf(0.0, shame - 8.0)
		hud.set_meter(shame)
	else:
		hud.say("Capo", ["Ne parliamo in privato.", "Interessante. Sei licenziabile.", "Silenzio imbarazzato...", "Mettiamolo a verbale."][rng.randi() % 4], Color(0.7, 0.85, 1.0))
		_shame(18.0)
	boss_gap = rng.randf_range(2.0, 3.2)
	get_tree().create_timer(0.7, false).timeout.connect(_boss_clear)


func _boss_clear() -> void:
	if not boss_waiting and state == S.PLAY:
		hud.clear_question2()


func _update_level(delta: float, diff: float) -> void:
	# capo
	if boss_waiting:
		boss_timer -= delta
		hud.set_answer_timer2(boss_timer / boss_limit)
		if boss_timer <= 0.0:
			boss_waiting = false
			hud.say("Capo", "...pronto? C'e' qualcuno? Ti sei bloccato?", Color(0.7, 0.85, 1.0))
			_shame(24.0)
			boss_gap = rng.randf_range(2.0, 3.0)
			hud.clear_question2()
	else:
		boss_gap -= delta
		if boss_gap <= 0.0:
			_boss_ask(diff)
	# la mamma parla e il microfono e' acceso: in call si sente tutto
	var leak := waiting and not muted and voice.playing
	screen.mom_leak = lerpf(screen.mom_leak, 1.0 if leak else 0.0, minf(1.0, delta * 6.0))
	if leak:
		shame = minf(100.0, shame + delta * 9.0)
		hud.set_meter(shame)
		if rng.randf() < delta * 0.8:
			screen.post(["Sara", "Gianni", "Marco"][rng.randi() % 3], ["chi e' che parla?", "e' tua mamma?", "signora buongiorno!", "mutati per favore"][rng.randi() % 4])
		if shame >= 100.0:
			_shame(0.0)
	# chiacchiere di sottofondo in chat
	flavor_t -= delta
	if flavor_t <= 0.0:
		if flavor_deck.is_empty():
			flavor_deck = FLAVOR.duplicate()
			flavor_deck.shuffle()
		var fl: Array = flavor_deck.pop_back()
		screen.post(str(fl[0]), str(fl[1]))
		Forme.sfx(self, "ding.wav", -16.0, 1.4)
		flavor_t = rng.randf_range(4.0, 7.0)
		if rng.randf() < 0.3:
			screen.freeze = 2.0
	hud.set_stress(maxf(ansia / 100.0, clampf((shame - 50.0) / 50.0, 0.0, 1.0)))


func _animate(delta: float) -> void:
	boss_talk_t = maxf(0.0, boss_talk_t - delta)
	screen.boss_talk = boss_talk_t > 0.0
	screen.muted = muted
	screen.me_talk = maxf(0.0, screen.me_talk - delta * 0.7)
	screen.shame = maxf(0.0, screen.shame - delta * 1.5)
	screen.freeze = maxf(0.0, screen.freeze - delta)
	screen.hand = fmod(t, 9.0) < 4.5
	pill.muted = muted
	# il telefono si illumina quando la mamma parla
	var ringing := waiting or (state == S.PLAY and ring.playing)
	phone_mat.emission_energy_multiplier = 1.4 + sin(t * 8.0) * 0.6 if ringing else 0.35
	# il led della webcam si spegne quando la call si "blocca"
	if cam_led != null:
		cam_led.emission_energy_multiplier = 2.0 if screen.freeze <= 0.0 else 0.2
	shake = maxf(0.0, shake - delta * 2.0)
	var sh := Vector3(rng.randf_range(-1, 1), rng.randf_range(-1, 1), 0) * shake * 0.006
	cam.position = EYE + Vector3(sin(t * 0.5) * 0.004, sin(t * 1.3) * 0.003, 0) + sh
