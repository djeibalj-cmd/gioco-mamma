extends CanvasLayer
# Interfaccia del livello 3D: tempo, ansia della mamma, schermata di chiamata
# stile smartphone, avvisi al centro, effetto vignetta da stress, schermate intro/fine.
#
# Foto della mamma (facoltative): metti in res://assets/mamma/ i file
# normale.png, felice.png, arrabbiata.png, scioccata.png, preoccupata.png
# e verranno mostrati nella chiamata al posto dell'iniziale.

const W := 1280.0
const H := 720.0
const MOOD_COLORS := {
	"normale": Color(0.36, 0.55, 0.95),
	"felice": Color(0.3, 0.82, 0.45),
	"arrabbiata": Color(0.95, 0.25, 0.22),
	"scioccata": Color(0.98, 0.62, 0.15),
	"preoccupata": Color(0.85, 0.7, 0.25),
}

const KEYS := ["I", "O", "P"]   # tasti per rispondere

var level_title := "LIVELLO 1  ·  IL CAMERIERE"   # da impostare prima di add_child
var notice_y := 300.0                             # altezza degli avvisi al centro (prima di add_child)
var ansia_title := "ANSIA DELLA MAMMA"            # livello 5: "RABBIA DELLA MAMMA" (prima di add_child)
var status_text := ""                             # se non vuoto sostituisce "In chiamata · 00:00"
var talking := false
var voice := false              # true mentre si sente la voce della mamma (anima le onde)
var peek := true                # false: le risposte non si leggono (livello 2: non stai guardando il telefono)
var cur_answers: Array = []
var subtitle_t := 0.0
var splash_t := -1.0
var call_time := 0.0
var notice_t := 0.0
var reaction_t := 0.0

var vignette: ColorRect
var time_bar: ProgressBar
var time_label: Label
var ansia_bar: ProgressBar
var ansia_fill: StyleBoxFlat
var card: Panel
var avatar: Panel
var avatar_style: StyleBoxFlat
var avatar_letter: Label
var avatar_photo: TextureRect
var status_label: Label
var wave: Array[ColorRect] = []
var question: Label
var answer_panels: Array[Panel] = []
var answer_styles: Array[StyleBoxFlat] = []
var answer_labels: Array[Label] = []
var answer_bar: ProgressBar
var reaction: Label
var notice_label: Label
var meter_panel: Panel
var meter_label: Label
var meter_bar: ProgressBar
var meter_fill: StyleBoxFlat
var meter_col := Color(0.95, 0.35, 0.55)
var hint_label: Label
# livello 4: seconda barra (sudore) e seconda conversazione (la selezionatrice, tasti 1/2/3)
var meter2_panel: Panel
var meter2_label: Label
var meter2_bar: ProgressBar
var meter2_fill: StyleBoxFlat
var card2: Panel
var card2_name: Label
var question2: Label
var answer2_panels: Array[Panel] = []
var answer2_styles: Array[StyleBoxFlat] = []
var answer2_labels: Array[Label] = []
var answer2_bar: ProgressBar
var sweat_v := 0.0
var shader_t := 0.0
var subtitle: Label
var splash_rect: ColorRect
var overlay: ColorRect
var overlay_title: Label
var overlay_body: Label
var photos := {}


func _ready() -> void:
	layer = 5
	for m in MOOD_COLORS:
		var p := "res://assets/mamma/%s.png" % m
		if ResourceLoader.exists(p):
			photos[m] = load(p)
		elif FileAccess.file_exists(p):
			var img := Image.load_from_file(p)
			if img != null and not img.is_empty():
				photos[m] = ImageTexture.create_from_image(img)
	_build()


# ------------------------------------------------------------ costruzione

func _style(bg: Color, radius: int, border: Color = Color(0, 0, 0, 0), bw: int = 0) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.set_corner_radius_all(radius)
	if bw > 0:
		s.border_color = border
		s.set_border_width_all(bw)
	s.anti_aliasing = true
	return s


func _label(parent: Node, txt: String, pos: Vector2, size: Vector2, fs: int, col: Color = Color.WHITE, outline: bool = false) -> Label:
	var l := Label.new()
	l.text = txt
	l.position = pos
	l.size = size
	l.add_theme_font_size_override("font_size", fs)
	l.add_theme_color_override("font_color", col)
	if outline:
		l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
		l.add_theme_constant_override("outline_size", 8)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(l)
	return l


func _panel(parent: Node, pos: Vector2, size: Vector2, style: StyleBoxFlat) -> Panel:
	var p := Panel.new()
	p.position = pos
	p.size = size
	p.add_theme_stylebox_override("panel", style)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(p)
	return p


func _bar(parent: Node, pos: Vector2, size: Vector2, fill: StyleBoxFlat) -> ProgressBar:
	var b := ProgressBar.new()
	b.position = pos
	b.size = size
	b.min_value = 0
	b.max_value = 100
	b.show_percentage = false
	b.add_theme_stylebox_override("background", _style(Color(1, 1, 1, 0.12), 4))
	b.add_theme_stylebox_override("fill", fill)
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(b)
	return b


func _build() -> void:
	# vignetta e aberrazione cromatica che aumentano con lo stress
	vignette = ColorRect.new()
	vignette.size = Vector2(W, H)
	vignette.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sh := Shader.new()
	sh.code = """
shader_type canvas_item;
uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap;
uniform float stress = 0.0;
uniform float sweat = 0.0;     // livello 4: gocce di sudore che colano sugli occhi (0..1)
uniform float time = 0.0;
float h1(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
void fragment() {
	vec2 uv = SCREEN_UV;
	// gocce: due strati di celle, ogni goccia scivola giu' a velocita' diversa e deforma l'immagine
	vec2 drop = vec2(0.0);
	float mask = 0.0;
	if (sweat > 0.01) {
		for (int layer = 0; layer < 2; layer++) {
			float sc = layer == 0 ? 6.0 : 11.0;
			vec2 g = uv * vec2(16.0 / 9.0, 1.0) * sc;
			vec2 cell = floor(g);
			float pres = h1(cell + float(layer) * 7.31);
			// piu' sudore = piu' gocce; si concentrano in alto (la fronte) e ai lati
			float bias = 1.0 - uv.y * 0.6;
			if (pres < sweat * 0.75 * bias) {
				float sp = 0.04 + 0.08 * h1(cell + 3.1);
				vec2 cpos = vec2(0.25 + 0.5 * h1(cell + 1.7), fract(0.15 + 0.7 * h1(cell + 2.9) + time * sp));
				vec2 dd = fract(g) - cpos;
				dd.y *= 0.75;
				float rad = (layer == 0 ? 0.2 : 0.14) * (0.55 + 0.45 * h1(cell + 5.0));
				float m = smoothstep(rad, rad * 0.55, length(dd));
				// scia bagnata sopra la goccia
				float trail = smoothstep(0.05, 0.0, abs(dd.x)) * smoothstep(0.0, -0.35, dd.y) * 0.35;
				drop += dd * m * 0.07 / sc * 6.0;
				mask = max(mask, max(m, trail));
			}
		}
	}
	vec2 suv = uv - drop;
	float blur = smoothstep(0.55, 1.0, sweat) * 1.6 + mask * 1.2;
	vec2 c = uv - 0.5;
	float d = dot(c, c);
	vec2 off = c * d * (0.006 + stress * 0.03);
	vec3 col;
	col.r = textureLod(screen_tex, suv + off, blur).r;
	col.g = textureLod(screen_tex, suv, blur).g;
	col.b = textureLod(screen_tex, suv - off, blur).b;
	col += vec3(0.06) * mask * sweat;
	float vig = smoothstep(0.12, 0.6, d * (1.4 + stress * 1.2));
	vec3 tint = mix(vec3(0.0), vec3(0.35, 0.0, 0.0), stress);
	col = mix(col, tint, vig * (0.55 + 0.35 * stress));
	COLOR = vec4(col, 1.0);
}
"""
	var sm := ShaderMaterial.new()
	sm.shader = sh
	vignette.material = sm
	add_child(vignette)

	# tempo (in alto a sinistra)
	var tl := _panel(self, Vector2(24, 22), Vector2(340, 74), _style(Color(0.04, 0.05, 0.07, 0.6), 16))
	_label(tl, level_title, Vector2(18, 10), Vector2(250, 24), 15, Color(1, 1, 1, 0.75))
	time_label = _label(tl, "60", Vector2(270, 8), Vector2(52, 30), 22, Color.WHITE)
	time_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	time_bar = _bar(tl, Vector2(18, 46), Vector2(304, 8), _style(Color(1, 1, 1, 0.85), 4))

	# ansia (in alto a destra)
	var ar := _panel(self, Vector2(W - 364, 22), Vector2(340, 74), _style(Color(0.04, 0.05, 0.07, 0.6), 16))
	_label(ar, ansia_title, Vector2(18, 10), Vector2(300, 24), 15, Color(1, 0.75, 0.75, 0.9))
	ansia_fill = _style(Color(0.3, 0.8, 0.4), 4)
	ansia_bar = _bar(ar, Vector2(18, 46), Vector2(304, 8), ansia_fill)

	# chiamata (a destra)
	card = _panel(self, Vector2(W - 404, 128), Vector2(380, 470), _style(Color(0.05, 0.06, 0.08, 0.78), 24, Color(1, 1, 1, 0.08), 1))
	# foto profilo quadrata (stile WhatsApp) con bordo colorato secondo l'umore
	avatar_style = _style(MOOD_COLORS["normale"], 26)
	avatar = _panel(card, Vector2(20, 20), Vector2(104, 104), avatar_style)
	avatar_letter = _label(avatar, "M", Vector2(0, 24), Vector2(104, 56), 40, Color.WHITE)
	avatar_letter.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	avatar_photo = TextureRect.new()
	avatar_photo.position = Vector2(4, 4)
	avatar_photo.size = Vector2(96, 96)
	avatar_photo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	avatar_photo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	avatar_photo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	avatar.add_child(avatar_photo)
	_label(card, "Mamma ", Vector2(140, 20), Vector2(230, 34), 26, Color.WHITE)
	status_label = _label(card, "In chiamata · 00:00", Vector2(140, 52), Vector2(230, 24), 15, Color(1, 1, 1, 0.55))
	for i in 16:
		var b := ColorRect.new()
		b.color = Color(0.45, 0.95, 0.6, 0.75)
		b.position = Vector2(140 + i * 14, 102)
		b.size = Vector2(6, 4)
		b.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_child(b)
		wave.append(b)
	question = _label(card, "", Vector2(20, 142), Vector2(340, 98), 22, Color.WHITE)
	for i in 3:
		var st := _style(Color(1, 1, 1, 0.07), 14)
		var p := _panel(card, Vector2(20, 246 + i * 62), Vector2(340, 54), st)
		var key := _panel(p, Vector2(10, 9), Vector2(36, 36), _style(Color(1, 1, 1, 0.15), 10))
		var kl := _label(key, KEYS[i], Vector2(0, 4), Vector2(36, 28), 18, Color.WHITE)
		kl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		var al := _label(p, "", Vector2(56, 6), Vector2(276, 44), 16, Color(1, 1, 1, 0.92))
		al.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		answer_panels.append(p)
		answer_styles.append(st)
		answer_labels.append(al)
	answer_bar = _bar(card, Vector2(20, 440), Vector2(340, 6), _style(Color(1, 0.82, 0.4), 3))
	hint_label = _label(card, "", Vector2(20, 250), Vector2(340, 170), 20, Color(1, 0.9, 0.75), true)
	hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER

	# barra in piu' (livello 2: interesse di lei), sotto il tempo; nascosta finche' non serve
	meter_panel = _panel(self, Vector2(24, 108), Vector2(340, 74), _style(Color(0.04, 0.05, 0.07, 0.6), 16))
	meter_label = _label(meter_panel, "", Vector2(18, 10), Vector2(300, 24), 15, Color(1, 0.8, 0.88, 0.95))
	meter_fill = _style(meter_col, 4)
	meter_bar = _bar(meter_panel, Vector2(18, 46), Vector2(304, 8), meter_fill)
	meter_panel.visible = false
	meter2_panel = _panel(self, Vector2(24, 194), Vector2(340, 74), _style(Color(0.04, 0.05, 0.07, 0.6), 16))
	meter2_label = _label(meter2_panel, "", Vector2(18, 10), Vector2(300, 24), 15, Color(0.75, 0.9, 1.0, 0.95))
	meter2_fill = _style(Color(0.45, 0.75, 1.0), 4)
	meter2_bar = _bar(meter2_panel, Vector2(18, 46), Vector2(304, 8), meter2_fill)
	meter2_panel.visible = false
	# scheda delle domande della selezionatrice (a sinistra, simmetrica alla chiamata della mamma)
	card2 = _panel(self, Vector2(24, 282), Vector2(380, 306), _style(Color(0.06, 0.06, 0.08, 0.8), 22, Color(1, 1, 1, 0.08), 1))
	var badge := _panel(card2, Vector2(18, 16), Vector2(44, 44), _style(Color(0.2, 0.26, 0.45), 22))
	var bl := _label(badge, "RF", Vector2(0, 9), Vector2(44, 26), 17, Color.WHITE)
	bl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	card2_name = _label(card2, "Dott.ssa Ferraris", Vector2(74, 14), Vector2(290, 26), 19, Color.WHITE)
	_label(card2, "ti sta facendo una domanda", Vector2(74, 38), Vector2(290, 20), 13, Color(1, 1, 1, 0.5))
	question2 = _label(card2, "", Vector2(18, 68), Vector2(346, 56), 18, Color.WHITE)
	for i in 3:
		var st := _style(Color(1, 1, 1, 0.07), 12)
		var p := _panel(card2, Vector2(18, 128 + i * 52), Vector2(346, 46), st)
		var key := _panel(p, Vector2(8, 7), Vector2(32, 32), _style(Color(0.45, 0.6, 1.0, 0.3), 9))
		var kl := _label(key, str(i + 1), Vector2(0, 3), Vector2(32, 26), 17, Color.WHITE)
		kl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		var al := _label(p, "", Vector2(48, 3), Vector2(292, 40), 15, Color(1, 1, 1, 0.92))
		al.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		answer2_panels.append(p)
		answer2_styles.append(st)
		answer2_labels.append(al)
	answer2_bar = _bar(card2, Vector2(18, 288), Vector2(346, 6), _style(Color(0.55, 0.7, 1.0), 3))
	card2.visible = false

	# battute dei personaggi in basso al centro
	subtitle = _label(self, "", Vector2(60, 600), Vector2(780, 90), 24, Color.WHITE, true)
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM

	# schizzo (vino in faccia): rosso che cola
	splash_rect = ColorRect.new()
	splash_rect.size = Vector2(W, H)
	splash_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var ssh := Shader.new()
	ssh.code = """
shader_type canvas_item;
uniform float amount = 0.0;
uniform float drip = 0.0;
float h(float x) { return fract(sin(x * 127.1) * 43758.5453); }
void fragment() {
	vec2 uv = UV;
	float col_id = floor(uv.x * 36.0);
	float dl = 0.25 + 0.75 * h(col_id);
	float wob = 0.5 + 0.5 * sin(uv.x * 140.0 + h(col_id) * 6.0);
	float edge = 0.15 + drip * dl + wob * 0.04;
	float wet = smoothstep(edge + 0.02, edge - 0.02, uv.y);
	float blob = smoothstep(0.75, 0.15, length((uv - vec2(0.5, 0.35)) * vec2(1.4, 1.0)));
	float a = clamp(max(wet, blob), 0.0, 1.0) * amount;
	vec3 c = mix(vec3(0.35, 0.01, 0.05), vec3(0.6, 0.04, 0.09), h(col_id + 3.0) * 0.6 + uv.y * 0.3);
	COLOR = vec4(c, a * 0.93);
}
"""
	var ssm := ShaderMaterial.new()
	ssm.shader = ssh
	splash_rect.material = ssm
	splash_rect.visible = false
	add_child(splash_rect)
	reaction = _label(self, "", Vector2(W - 404, 608), Vector2(380, 80), 20, Color.WHITE, true)
	reaction.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

	notice_label = _label(self, "", Vector2(200, notice_y), Vector2(660, 60), 36, Color(1, 0.85, 0.6), true)
	notice_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

	# schermata intro / fine
	overlay = ColorRect.new()
	overlay.size = Vector2(W, H)
	overlay.color = Color(0.02, 0.02, 0.03, 0.72)
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(overlay)
	var box := _panel(overlay, Vector2(W * 0.5 - 330, 120), Vector2(660, 480), _style(Color(0.06, 0.07, 0.09, 0.92), 28, Color(1, 1, 1, 0.1), 1))
	overlay_title = _label(box, "", Vector2(30, 34), Vector2(600, 60), 40, Color(1, 0.82, 0.45))
	overlay_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	overlay_body = _label(box, "", Vector2(40, 110), Vector2(580, 350), 21, Color(1, 1, 1, 0.9))
	overlay_body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	clear_question()
	set_mood("normale")


# ------------------------------------------------------------ API usata dal livello

func set_time(left: float, total: float) -> void:
	time_label.text = str(int(ceil(maxf(left, 0.0))))
	time_bar.value = clampf(left / total, 0.0, 1.0) * 100.0


func set_ansia(v: float) -> void:
	ansia_bar.value = clampf(v, 0.0, 100.0)
	ansia_fill.bg_color = Color(0.3, 0.8, 0.4).lerp(Color(0.95, 0.2, 0.2), clampf(v / 100.0, 0.0, 1.0))


func set_stress(v: float) -> void:
	(vignette.material as ShaderMaterial).set_shader_parameter("stress", clampf(v, 0.0, 1.0))


func set_mood(m: String) -> void:
	avatar_style.bg_color = MOOD_COLORS.get(m, MOOD_COLORS["normale"])
	if photos.has(m):
		avatar_photo.texture = photos[m]
	elif photos.has("normale"):
		avatar_photo.texture = photos["normale"]
	else:
		avatar_photo.texture = null
	avatar_letter.visible = avatar_photo.texture == null


func show_question(q: String, answers: Array) -> void:
	question.text = "“" + q + "”"
	cur_answers = answers.duplicate()
	for i in 3:
		answer_styles[i].bg_color = Color(1, 1, 1, 0.07)
		answer_panels[i].modulate = Color(1, 1, 1, 1)
	_refresh_answers()
	talking = true


func clear_question() -> void:
	question.text = "…"
	cur_answers = []
	for i in 3:
		answer_panels[i].modulate = Color(1, 1, 1, 0.35)
	_refresh_answers()
	answer_bar.value = 0
	talking = false


# Livello 2: le risposte si leggono solo guardando il telefono (peek = true).
func set_peek(open: bool) -> void:
	if open == peek:
		return
	peek = open
	_refresh_answers()


func _refresh_answers() -> void:
	var has := cur_answers.size() == 3
	for i in 3:
		if not has:
			answer_labels[i].text = ""
		elif peek:
			answer_labels[i].text = str(cur_answers[i])
		else:
			answer_labels[i].text = ""
		answer_labels[i].visible = peek or not has
	hint_label.text = "" if peek or not has else "Le risposte sono sul telefono...\n\nTieni premuto  SPAZIO\nper abbassare lo sguardo"
	card.modulate = Color(1, 1, 1, 1.0 if peek else 0.8)


func show_meter(title: String, col: Color) -> void:
	meter_label.text = title
	meter_col = col
	meter_panel.visible = true


func set_meter(v: float) -> void:
	meter_bar.value = clampf(v, 0.0, 100.0)
	var low := clampf((40.0 - v) / 40.0, 0.0, 1.0)
	meter_fill.bg_color = meter_col.lerp(Color(0.55, 0.55, 0.6), low * 0.6)


func show_meter2(title: String, col: Color) -> void:
	meter2_label.text = title
	meter2_fill.bg_color = col
	meter2_panel.visible = true


# v: 0..100. La barra del sudore diventa rossa quando e' quasi piena.
func set_meter2(v: float) -> void:
	meter2_bar.value = clampf(v, 0.0, 100.0)
	meter2_fill.bg_color = Color(0.45, 0.75, 1.0).lerp(Color(1.0, 0.3, 0.25), clampf((v - 55.0) / 40.0, 0.0, 1.0))


func set_sweat(v: float) -> void:
	sweat_v = clampf(v, 0.0, 1.0)


func show_card2(on: bool) -> void:
	card2.visible = on


func show_question2(q: String, answers: Array) -> void:
	question2.text = "“" + q + "”"
	for i in 3:
		answer2_styles[i].bg_color = Color(1, 1, 1, 0.07)
		answer2_labels[i].text = str(answers[i])
		answer2_panels[i].modulate = Color(1, 1, 1, 1)
	card2.modulate = Color(1, 1, 1, 1)


func clear_question2() -> void:
	question2.text = "…"
	for i in 3:
		answer2_labels[i].text = ""
		answer2_panels[i].modulate = Color(1, 1, 1, 0.35)
	answer2_bar.value = 0
	card2.modulate = Color(1, 1, 1, 0.75)


func set_answer_timer2(frac: float) -> void:
	answer2_bar.value = clampf(frac, 0.0, 1.0) * 100.0


func mark_answer2(slot: int, good: bool) -> void:
	if slot >= 0 and slot < 3:
		answer2_styles[slot].bg_color = Color(0.25, 0.75, 0.4, 0.55) if good else Color(0.9, 0.25, 0.25, 0.55)


func say(who: String, txt: String, col: Color = Color(1, 0.82, 0.9)) -> void:
	subtitle.text = who + ":  «" + txt + "»" if who != "" else txt
	subtitle.add_theme_color_override("font_color", col)
	subtitle_t = 2.8


func splash() -> void:
	splash_t = 0.0
	splash_rect.visible = true


func set_answer_timer(frac: float) -> void:
	answer_bar.value = clampf(frac, 0.0, 1.0) * 100.0


func mark_answer(slot: int, good: bool) -> void:
	if slot >= 0 and slot < 3:
		answer_styles[slot].bg_color = Color(0.25, 0.75, 0.4, 0.55) if good else Color(0.9, 0.25, 0.25, 0.55)


func react(txt: String, good: bool) -> void:
	reaction.text = txt
	reaction.add_theme_color_override("font_color", Color(0.6, 1.0, 0.65) if good else Color(1.0, 0.55, 0.5))
	reaction_t = 2.5


func notice(txt: String) -> void:
	notice_label.text = txt
	notice_t = 1.1


func show_overlay(title: String, body: String) -> void:
	overlay_title.text = title
	overlay_body.text = body
	overlay.visible = true


func hide_overlay() -> void:
	overlay.visible = false


func _process(delta: float) -> void:
	call_time += delta
	shader_t += delta
	var vm := vignette.material as ShaderMaterial
	vm.set_shader_parameter("time", shader_t)
	vm.set_shader_parameter("sweat", sweat_v)
	status_label.text = status_text if status_text != "" else "In chiamata · %02d:%02d" % [int(call_time) / 60, int(call_time) % 60]
	for i in wave.size():
		var target := 4.0
		if voice:
			target = 4.0 + absf(sin(call_time * 9.0 + float(i) * 0.7) * cos(call_time * 3.3 + float(i) * 1.3)) * 30.0
		var b := wave[i]
		b.size.y = lerpf(b.size.y, target, minf(1.0, delta * 14.0))
		b.position.y = 104.0 - b.size.y * 0.5
	if notice_t > 0.0:
		notice_t -= delta
		notice_label.modulate.a = clampf(notice_t * 2.0, 0.0, 1.0)
	if reaction_t > 0.0:
		reaction_t -= delta
		reaction.modulate.a = clampf(reaction_t, 0.0, 1.0)
	if subtitle_t > 0.0:
		subtitle_t -= delta
		subtitle.modulate.a = clampf(subtitle_t * 2.0, 0.0, 1.0)
	if splash_t >= 0.0:
		splash_t += delta
		var sm := splash_rect.material as ShaderMaterial
		sm.set_shader_parameter("amount", clampf(splash_t * 8.0, 0.0, 1.0) * clampf(4.5 - splash_t, 0.0, 1.0))
		sm.set_shader_parameter("drip", clampf(splash_t * 0.35, 0.0, 1.0))
		if splash_t > 4.5:
			splash_t = -1.0
			splash_rect.visible = false
