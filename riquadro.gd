extends Control
# Decorazioni "meme" del riquadro di inizio / fine livello, tutte disegnate col codice
# (niente immagini esterne, niente font con le emoji: si vede uguale su ogni PC).
# tema: cameriere, appuntamento, fuga, colloquio, mamma, funambolo, funerale, call, patente, aldila
# umore: intro, win, lose
#   - intro: adesivi e oggetti a tema del livello ai lati del riquadro
#   - win:   coppa d'oro sopra il titolo, coriandoli, adesivo "GG EZ" + battuta del livello
#   - lose:  emoji che piange a dirotto, pioggia di lacrime, "premi F", timbro SKILL ISSUE

const W := 1280.0
const H := 720.0
const BOX := Rect2(280, 80, 720, 560)

var tema := "mamma"
var umore := "intro"
var t := 0.0
var font_b: Font
var font_m: Font
var bits: Array = []          # coriandoli o lacrime

const WIN_LINES := {
	"cameriere": "Mancia: 0 euro\nRispetto mamma: +100",
	"appuntamento": "Secondo appuntamento\nSBLOCCATO",
	"fuga": "Carabinieri seminati.\nLa mamma no.",
	"colloquio": "ASSUNTO!\n(stage non retribuito)",
	"mamma": "Boss finale battuto.\nOra lava i piatti.",
	"funambolo": "Arrivato vivo.\nIl giubbotto pero' no.",
	"funerale": "Zero risate.\nIl gatto ringrazia.",
	"call": "Sopravvissuto alla call.\nPoteva essere una mail.",
	"patente": "PROMOSSO\n(per disperazione)",
	"aldila": "Posto fisso.\nEterno. Finalmente.",
	"eredita": "Hai ereditato:\nuna dentiera e un gatto.",
	"dentista": "Zero carie.\n380 euro.",
	"inferno": "Uscito dall'Inferno.\nOdore di fumo: 100%",
	"purgatorio": "7 P cancellate.\nLa fronte e' pulita.",
	"paradiso": "Era tutto un sogno.\nAlzati, che e' tardi.",
}
const LOSE_LINES := {
	"cameriere": "Il panino e' caduto.\nCome i tuoi sogni.",
	"appuntamento": "Giulia ha visualizzato\ne non ha risposto.",
	"fuga": "Arrestato.\nLa mamma lo sapra' dal TG.",
	"colloquio": "\"Le faremo sapere.\"\n(spoiler: no)",
	"mamma": "La ciabatta\nnon perdona.",
	"funambolo": "800 metri di volo.\nAlmeno panoramico.",
	"funerale": "Hai riso.\nIl prossimo funerale\ne' il tuo.",
	"call": "Licenziato in diretta.\n14 testimoni.",
	"patente": "Bocciato.\nCome papa'. Sei volte.",
	"aldila": "Dio ti ha rimandato\ndalla mamma.",
	"eredita": "La zia si e' presa tutto.\nAnche la tua dignita'.",
	"dentista": "Svenuto sulla poltrona.\nCon la bocca aperta.",
	"inferno": "Bruciato.\nLa mamma porta la crema.",
	"purgatorio": "Tramontato il sole.\nE la tua dignita'.",
	"paradiso": "Anche in Paradiso\nhai fatto arrabbiare\nla mamma.",
}


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size = Vector2(W, H)


func setup(p_tema: String, p_umore: String) -> void:
	tema = p_tema
	umore = p_umore
	t = 0.0
	bits.clear()
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	if umore == "win":
		var cols := [Color(1, 0.84, 0.2), Color(0.3, 0.9, 0.4), Color(1, 1, 1), Color(0.95, 0.3, 0.35), Color(0.3, 0.6, 1.0), Color(1, 0.55, 0.15)]
		for i in 90:
			bits.append({"p": Vector2(rng.randf_range(0, W), rng.randf_range(-H, 0)), "v": rng.randf_range(70, 150),
				"sway": rng.randf_range(0.5, 2.0), "ph": rng.randf_range(0, TAU), "rot": rng.randf_range(0, TAU),
				"spin": rng.randf_range(-6, 6), "c": cols[i % cols.size()], "s": rng.randf_range(6, 12)})
	elif umore == "lose":
		for i in 40:
			var x := rng.randf_range(0, 270) if i % 2 == 0 else rng.randf_range(1010, W)
			bits.append({"p": Vector2(x, rng.randf_range(-H, H)), "v": rng.randf_range(90, 180), "s": rng.randf_range(5, 9)})


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	t += delta
	for b in bits:
		var p: Vector2 = b["p"]
		p.y += float(b["v"]) * delta
		if umore == "win":
			p.x += sin(t * float(b["sway"]) + float(b["ph"])) * 30.0 * delta
			b["rot"] = float(b["rot"]) + float(b["spin"]) * delta
		if p.y > H + 20:
			p.y = -20
		b["p"] = p
	queue_redraw()


func _draw() -> void:
	if umore == "win":
		_draw_confetti()
		_sticker(Vector2(150, 250), -0.16, "GG EZ", Color(0.12, 0.62, 0.25), Color.WHITE, 46)
		_level_icon(Vector2(1135, 250))
		_sticker(Vector2(1135, 450), 0.08, WIN_LINES.get(tema, ""), Color(1, 0.97, 0.88), Color(0.1, 0.35, 0.12), 19)
		_thumb_stamp(Vector2(150, 470), -0.1)
		_sparkle(Vector2(1120, 220), 26.0, t * 3.0)
		_sparkle(Vector2(1200, 290), 16.0, t * 3.0 + 1.5)
		_trophy(Vector2(640, 92), 1.05)
		return
	if umore == "lose":
		_draw_tears_rain()
		_f_key(Vector2(150, 260), -0.08)
		_level_icon(Vector2(1135, 250))
		_sticker(Vector2(1130, 450), 0.07, LOSE_LINES.get(tema, ""), Color(0.16, 0.05, 0.06), Color(1, 0.85, 0.82), 19)
		_stamp(Vector2(150, 480), -0.25, "SKILL ISSUE", Color(1, 0.25, 0.2))
		_crying(Vector2(640, 88), 0.95)
		return
	match tema:
		"cameriere":
			_sticker(Vector2(145, 215), -0.12, "POV:\nla mamma chiama\nmentre servi\n40 tavoli", Color(1, 0.96, 0.55), Color(0.2, 0.15, 0.05), 19)
			_panino(Vector2(150, 480), 1.15, sin(t * 2.2) * 0.25)
			_phone(Vector2(1135, 235), 1.0)
			_sticker(Vector2(1130, 480), 0.1, "Equilibrio: 3%\nAnsia: 100%", Color(0.98, 0.98, 0.96), Color(0.1, 0.3, 0.15), 20)
		"appuntamento":
			for i in 7:
				var hp := Vector2(fmod(60.0 + i * 197.0, W), H - fmod(t * (28.0 + i * 5.0) + i * 130.0, H + 60.0))
				if hp.x > 290 and hp.x < 990:
					hp.x += 720.0 if i % 2 == 0 else -720.0
				_heart(hp, 10.0 + (i % 3) * 5.0, Color(1, 0.35, 0.5, 0.75))
			_sticker(Vector2(145, 230), -0.1, "Giulia: \"chi e'?\"\nIo: \"...nessuno\"", Color(1, 0.92, 0.95), Color(0.45, 0.05, 0.15), 20)
			_candle(Vector2(150, 470), 1.1)
			_red_flag(Vector2(1120, 250), 1.0)
			_sticker(Vector2(1135, 480), 0.12, "Mamma: 3 chiamate\nperse", Color(0.85, 0.12, 0.2), Color.WHITE, 20)
		"fuga":
			_siren(Vector2(300, 92), true)
			_siren(Vector2(980, 92), false)
			_wanted(Vector2(150, 330), -0.08)
			_stars(Vector2(1135, 205))
			_sticker(Vector2(1135, 450), 0.1, "Paura dei carabinieri: 2/10\nPaura della mamma: 11/10", Color(1, 0.85, 0.1), Color(0.08, 0.08, 0.1), 17)
		"colloquio":
			_sticker(Vector2(145, 225), -0.1, "REQUISITI:\n25 anni, 30 anni\ndi esperienza", Color(0.96, 0.97, 1.0), Color(0.08, 0.15, 0.4), 19)
			_coffee(Vector2(150, 480), 1.1)
			for i in 3:
				var dp := Vector2(1080 + i * 45, 170 + fmod(t * 70.0 + i * 37.0, 120.0))
				_drop(dp, 12.0 + i * 3.0, Color(0.5, 0.8, 1.0, 0.9))
			_sticker(Vector2(1130, 420), 0.09, "Stipendio:\nvisibilita'", Color(0.25, 0.5, 0.95), Color.WHITE, 22)
			_sparkle(Vector2(1225, 372), 13.0, t * 4.0)
			_sparkle(Vector2(1040, 470), 10.0, t * 4.0 + 2.0)
		"mamma":
			_boss_bar()
			_slipper(Vector2(160, 330), 1.15, t * 4.0)
			_sticker(Vector2(150, 470), -0.1, "Ciabatta:\nprecisione 100%\nda 30 metri", Color(1, 0.6, 0.75), Color(0.35, 0.02, 0.12), 19)
			_sticker(Vector2(1130, 270), 0.1, "SPEEDRUN\n\"esci vivo\nda casa\" any%", Color(0.1, 0.1, 0.12), Color(0.4, 1.0, 0.5), 19)
			_stamp(Vector2(1130, 480), 0.2, "NESSUNA PIETA'", Color(1, 0.35, 0.2))
		"funambolo":
			_sticker(Vector2(145, 215), -0.1, "POV:\nla mamma chiama\nmentre sei appeso\na 800 metri", Color(1, 0.88, 0.6), Color(0.35, 0.12, 0.05), 19)
			_eagle(Vector2(150 + sin(t * 0.8) * 30.0, 440 + sin(t * 1.7) * 10.0), 1.2)
			_sticker(Vector2(1130, 240), 0.1, "Assicurazione\nsulla vita:\nscaduta ieri", Color(0.98, 0.98, 0.96), Color(0.6, 0.1, 0.1), 20)
			_stamp(Vector2(1130, 470), 0.18, "NO SAVE POINT", Color(1, 0.55, 0.25))
		"funerale":
			_sticker(Vector2(145, 215), -0.1, "Io che cerco\ndi non ridere\nal funerale", Color(0.95, 0.93, 0.88), Color(0.12, 0.1, 0.1), 20)
			_coffin(Vector2(150, 470), 1.0)
			_candle(Vector2(1215, 240), 0.9)
			_sticker(Vector2(1110, 260), 0.1, "Zio Gino ha\nlasciato tutto\nal gatto", Color(0.3, 0.2, 0.4), Color.WHITE, 19)
			_stamp(Vector2(1130, 480), 0.2, "NON RIDERE", Color(0.85, 0.75, 0.5))
		"call":
			_sticker(Vector2(145, 215), -0.1, "Poteva essere\nuna mail", Color(0.25, 0.45, 0.95), Color.WHITE, 24)
			_laptop(Vector2(150, 455), 1.0)
			_sticker(Vector2(1130, 240), 0.1, "Gianni:\ncam spenta\nda 3 mesi", Color(0.1, 0.1, 0.12), Color(0.6, 0.85, 1.0), 20)
			_stamp(Vector2(1130, 470), 0.18, "SEI MUTATO!", Color(1, 0.3, 0.3))
		"patente":
			_sticker(Vector2(145, 215), -0.1, "L'esaminatore\nha bocciato\nanche tua madre", Color(1, 0.95, 0.7), Color(0.2, 0.1, 0.05), 19)
			_traffic_light(Vector2(150, 470), 1.0)
			_sticker(Vector2(1130, 240), 0.1, "Buca protetta\ndalla\nSoprintendenza", Color(0.95, 0.95, 0.95), Color(0.75, 0.1, 0.1), 19)
			_stamp(Vector2(1130, 470), 0.18, "FOGLIO ROSA", Color(1, 0.5, 0.65))
		"eredita":
			_boss_bar("ZIA CARMELA, la Vipera del Testamento", Color(0.6, 0.2, 0.85))
			_handbag(Vector2(155, 330), 1.1, sin(t * 3.0) * 0.25)
			_sticker(Vector2(150, 480), -0.1, "\"Lo zio voleva\ncosi'\" (fonte:\nlei)", Color(0.95, 0.85, 1.0), Color(0.3, 0.05, 0.35), 19)
			_sticker(Vector2(1130, 250), 0.1, "Eredita':\n1 dentiera d'oro\n1 gatto\n0 soldi", Color(0.1, 0.1, 0.12), Color(1.0, 0.85, 0.3), 19)
			_stamp(Vector2(1130, 480), 0.2, "CHI PRIMA ARRIVA", Color(0.8, 0.5, 1.0))
		"dentista":
			_sticker(Vector2(145, 215), -0.1, "Laurea in\nodontoiatria:\nuniversita' di\ninternet", Color(0.85, 1.0, 1.0), Color(0.0, 0.3, 0.35), 18)
			_tooth(Vector2(150, 470), 1.0)
			_sticker(Vector2(1130, 240), 0.1, "\"Senta solo\nun pizzico\"\n(bugia)", Color(1, 1, 1), Color(0.75, 0.1, 0.1), 20)
			_stamp(Vector2(1130, 470), 0.18, "APRA DI PIU'", Color(0.4, 0.95, 0.95))
		"inferno":
			_sticker(Vector2(145, 215), -0.1, "Lasciate ogni\nspunta blu\no voi ch'entrate", Color(0.2, 0.02, 0.0), Color(1.0, 0.6, 0.2), 19)
			_flame(Vector2(150, 470), 1.1)
			_sticker(Vector2(1130, 240), 0.1, "Guida:\nNonno Virgilio\n(morto nel 1987)", Color(1.0, 0.9, 0.6), Color(0.35, 0.1, 0.0), 19)
			_stamp(Vector2(1130, 470), 0.18, "GIRONE VIP", Color(1.0, 0.45, 0.1))
		"purgatorio":
			_sticker(Vector2(145, 215), -0.1, "Ogni P un peccato.\nOgni peccato\nuna telefonata\npersa.", Color(0.92, 0.94, 1.0), Color(0.2, 0.25, 0.45), 18)
			_big_p(Vector2(150, 470), 1.0)
			_sticker(Vector2(1130, 240), 0.1, "Salta.\nNon e' un\nconsiglio.", Color(0.15, 0.18, 0.3), Color(0.95, 0.95, 1.0), 20)
			_stamp(Vector2(1130, 470), 0.18, "PRIMA DEL TRAMONTO", Color(1.0, 0.7, 0.4))
		"paradiso":
			_boss_bar("LA MAMMA, come Beatrice", Color(1.0, 0.82, 0.3))
			_halo(Vector2(150, 470), 1.1)
			_sticker(Vector2(145, 215), -0.1, "Nove cieli.\nUna mamma.\nNessuna scusa.", Color(1.0, 0.97, 0.85), Color(0.5, 0.35, 0.05), 19)
			_stamp(Vector2(1130, 470), 0.18, "L'ULTIMA CHIAMATA", Color(1.0, 0.85, 0.35))
		"aldila":
			_sticker(Vector2(145, 215), -0.1, "Sportello anime\nchiuso 12-15\n(dal 1300)", Color(0.98, 0.94, 0.8), Color(0.45, 0.3, 0.05), 19)
			_ghost(Vector2(150, 460 + sin(t * 1.5) * 8.0), 1.1)
			_sticker(Vector2(1130, 240), 0.1, "Sei morto.\nLei chiama\nlo stesso.", Color(0.25, 0.25, 0.45), Color(1, 0.9, 0.6), 20)
			_stamp(Vector2(1130, 470), 0.18, "POSTO FISSO", Color(1, 0.85, 0.35))


# l'oggetto simbolo del livello (anche nelle schermate di vittoria / sconfitta)
func _level_icon(c: Vector2) -> void:
	match tema:
		"cameriere":
			_panino(c, 0.95, sin(t * 2.2) * 0.2)
		"appuntamento":
			_red_flag(c + Vector2(0, -10), 0.85)
		"fuga":
			_stars(c + Vector2(0, -20))
		"colloquio":
			_coffee(c + Vector2(0, 10), 0.95)
		"mamma":
			_slipper(c, 0.9, t * 4.0)
		"funambolo":
			_eagle(c, 1.0)
		"funerale":
			_coffin(c, 0.85)
		"call":
			_laptop(c, 0.9)
		"patente":
			_traffic_light(c, 0.85)
		"aldila":
			_ghost(c, 1.0)
		"eredita":
			_handbag(c, 0.95, sin(t * 3.0) * 0.2)
		"dentista":
			_tooth(c, 0.9)
		"inferno":
			_flame(c, 1.0)
		"purgatorio":
			_big_p(c, 0.9)
		"paradiso":
			_halo(c, 1.0)


# ------------------------------------------------------------ elementi base

func _flat(bg: Color, r: int, border: Color = Color(0, 0, 0, 0), bw: int = 0) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.set_corner_radius_all(r)
	s.anti_aliasing = true
	if bw > 0:
		s.border_color = border
		s.set_border_width_all(bw)
	return s


# adesivo stile social: bordo bianco spesso, ombra, testo centrato, nastro adesivo in cima
func _sticker(pos: Vector2, rot: float, txt: String, bg: Color, fg: Color, fs: int) -> void:
	if txt == "":
		return
	txt = tr(txt)
	var wob := sin(t * 1.6 + pos.x * 0.01) * 0.02
	var sz := font_b.get_multiline_string_size(txt, HORIZONTAL_ALIGNMENT_CENTER, -1, fs)
	var pad := Vector2(18, 12)
	var r := Rect2(-sz * 0.5 - pad, sz + pad * 2.0)
	# resta sempre dentro lo schermo (anche inclinato)
	var half := r.size.x * 0.5 * cos(rot) + r.size.y * 0.5 * absf(sin(rot)) + 14.0
	pos.x = clampf(pos.x, half, W - half)
	draw_set_transform(pos, rot + wob, Vector2.ONE)
	draw_style_box(_flat(Color(0, 0, 0, 0.4), 14), Rect2(r.position + Vector2(5, 8), r.size).grow(7))
	draw_style_box(_flat(Color(1, 1, 1), 16), r.grow(7))
	draw_style_box(_flat(bg, 11), r)
	draw_multiline_string(font_b, Vector2(-sz.x * 0.5, -sz.y * 0.5 + font_b.get_ascent(fs)), txt, HORIZONTAL_ALIGNMENT_CENTER, sz.x, fs, -1, fg)
	# pezzo di nastro adesivo
	draw_set_transform(pos + Vector2(0, r.position.y - 4).rotated(rot + wob), rot + wob - 0.12, Vector2.ONE)
	draw_rect(Rect2(-30, -9, 60, 18), Color(1, 0.97, 0.85, 0.55))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


# timbro inclinato (contorno doppio, testo vuoto come un timbro vero)
func _stamp(pos: Vector2, rot: float, txt: String, col: Color) -> void:
	txt = tr(txt)
	var fs := 30
	var sz := font_b.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs)
	var pulse := 1.0 + 0.04 * sin(t * 5.0)
	draw_set_transform(pos, rot, Vector2(pulse, pulse))
	var r := Rect2(-sz.x * 0.5 - 16, -sz.y * 0.5 - 8, sz.x + 32, sz.y + 16)
	draw_style_box(_flat(Color(0, 0, 0, 0.35), 8), r.grow(4))
	draw_style_box(_flat(Color(0, 0, 0, 0), 8, col, 4), r)
	draw_style_box(_flat(Color(0, 0, 0, 0), 6, Color(col, 0.7), 2), r.grow(-7))
	draw_string(font_b, Vector2(-sz.x * 0.5, font_b.get_ascent(fs) - sz.y * 0.5), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _ellipse(c: Vector2, rx: float, ry: float, n: int = 28, a0: float = 0.0, a1: float = TAU) -> PackedVector2Array:
	var p := PackedVector2Array()
	for i in n + 1:
		var a := a0 + (a1 - a0) * float(i) / float(n)
		p.append(c + Vector2(cos(a) * rx, sin(a) * ry))
	return p


func _heart(c: Vector2, s: float, col: Color) -> void:
	var p := PackedVector2Array()
	for i in 32:
		var a := float(i) / 32.0 * TAU
		p.append(c + Vector2(16.0 * pow(sin(a), 3), -(13.0 * cos(a) - 5.0 * cos(2 * a) - 2.0 * cos(3 * a) - cos(4 * a))) * s / 16.0)
	draw_colored_polygon(p, col)


func _star(c: Vector2, r: float, col: Color, rot: float = 0.0) -> void:
	var p := PackedVector2Array()
	for i in 10:
		var a := -PI * 0.5 + rot + float(i) / 10.0 * TAU
		p.append(c + Vector2(cos(a), sin(a)) * (r if i % 2 == 0 else r * 0.45))
	draw_colored_polygon(p, col)


func _sparkle(c: Vector2, r: float, ph: float) -> void:
	var k := 0.55 + 0.45 * sin(ph)
	var p := PackedVector2Array()
	for i in 8:
		var a := float(i) / 8.0 * TAU
		p.append(c + Vector2(cos(a), sin(a)) * (r * k if i % 2 == 0 else r * 0.18 * k))
	draw_colored_polygon(p, Color(1, 0.97, 0.75, 0.95))


func _drop(c: Vector2, s: float, col: Color) -> void:
	var p := PackedVector2Array()
	p.append(c + Vector2(0, -s * 1.6))
	for i in 17:
		var a := -0.15 * PI + float(i) / 16.0 * 1.3 * PI
		p.append(c + Vector2(cos(a), sin(a)) * s)
	draw_colored_polygon(p, col)
	draw_circle(c + Vector2(-s * 0.35, -s * 0.1), s * 0.22, Color(1, 1, 1, 0.7))


# ------------------------------------------------------------ vittoria / sconfitta

func _draw_confetti() -> void:
	for b in bits:
		var p: Vector2 = b["p"]
		var s: float = b["s"]
		draw_set_transform(p, float(b["rot"]), Vector2(1.0, absf(sin(float(b["rot"]) * 1.3)) * 0.8 + 0.2))
		draw_rect(Rect2(-s * 0.5, -s * 0.3, s, s * 0.6), b["c"])
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _draw_tears_rain() -> void:
	for b in bits:
		_drop(b["p"], float(b["s"]), Color(0.45, 0.75, 1.0, 0.55))


# coppa d'oro con manici, stella, base di legno e luccichii
func _trophy(c: Vector2, s: float) -> void:
	var bob := sin(t * 2.5) * 4.0
	draw_set_transform(c + Vector2(0, bob), sin(t * 1.7) * 0.04, Vector2(s, s))
	# raggi di luce dietro
	for i in 12:
		var a := t * 0.6 + float(i) / 12.0 * TAU
		var ray := PackedVector2Array([Vector2.ZERO, Vector2(cos(a - 0.09), sin(a - 0.09)) * 95.0, Vector2(cos(a + 0.09), sin(a + 0.09)) * 95.0])
		draw_colored_polygon(ray, Color(1, 0.92, 0.5, 0.16))
	var gold := Color(1.0, 0.78, 0.18)
	var dark := Color(0.78, 0.5, 0.05)
	var lite := Color(1.0, 0.95, 0.6)
	draw_arc(Vector2(-40, -22), 19, PI * 0.5, PI * 1.5, 24, dark, 9, true)
	draw_arc(Vector2(40, -22), 19, -PI * 0.5, PI * 0.5, 24, dark, 9, true)
	var cup := PackedVector2Array([Vector2(-46, -50), Vector2(46, -50), Vector2(44, -26), Vector2(36, -6), Vector2(22, 8), Vector2(8, 14),
		Vector2(-8, 14), Vector2(-22, 8), Vector2(-36, -6), Vector2(-44, -26)])
	var cols := PackedColorArray()
	for p in cup:
		cols.append(lite.lerp(dark, clampf((p.x + 46.0) / 92.0, 0.0, 1.0)))
	draw_polygon(cup, cols)
	draw_colored_polygon(_ellipse(Vector2(0, -50), 46, 8), Color(0.88, 0.62, 0.1))
	draw_colored_polygon(_ellipse(Vector2(0, -50), 40, 5), Color(0.55, 0.35, 0.03))
	draw_rect(Rect2(-7, 12, 14, 18), dark)
	draw_colored_polygon(_ellipse(Vector2(0, 16), 12, 5), gold)
	draw_colored_polygon(PackedVector2Array([Vector2(-24, 30), Vector2(24, 30), Vector2(30, 40), Vector2(-30, 40)]), gold)
	draw_rect(Rect2(-36, 40, 72, 16), Color(0.36, 0.2, 0.1))
	draw_rect(Rect2(-18, 44, 36, 8), lite)
	_star(Vector2(0, -24), 15.0, Color(1, 1, 0.85), sin(t * 2.0) * 0.2)
	draw_colored_polygon(PackedVector2Array([Vector2(-36, -44), Vector2(-28, -44), Vector2(-24, -8), Vector2(-30, -10)]), Color(1, 1, 1, 0.45))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	_sparkle(c + Vector2(-70, -30) * s, 14.0, t * 5.0)
	_sparkle(c + Vector2(72, -10) * s, 11.0, t * 5.0 + 2.0)
	_sparkle(c + Vector2(55, -62) * s, 9.0, t * 5.0 + 4.0)


# faccina gialla che piange a dirotto (fontane di lacrime, bocca spalancata)
func _crying(c: Vector2, s: float) -> void:
	var sob := sin(t * 14.0) * 2.0 if fmod(t, 1.4) < 0.7 else 0.0
	draw_set_transform(c + Vector2(0, sob), sin(t * 3.0) * 0.05, Vector2(s, s))
	draw_circle(Vector2(3, 5), 52, Color(0, 0, 0, 0.3))
	var face := _ellipse(Vector2.ZERO, 50, 50, 40)
	var fc := PackedColorArray()
	for p in face:
		fc.append(Color(1.0, 0.88, 0.3).lerp(Color(0.98, 0.62, 0.12), clampf((p.y + 50.0) / 100.0, 0.0, 1.0)))
	draw_polygon(face, fc)
	draw_arc(Vector2.ZERO, 50, 0, TAU, 48, Color(0.8, 0.45, 0.05), 3, true)
	# sopracciglia tristi
	draw_line(Vector2(-36, -26), Vector2(-12, -34), Color(0.45, 0.22, 0.05), 5, true)
	draw_line(Vector2(36, -26), Vector2(12, -34), Color(0.45, 0.22, 0.05), 5, true)
	# occhi strizzati
	draw_arc(Vector2(-21, -10), 11, PI * 1.05, PI * 1.95, 12, Color(0.35, 0.16, 0.04), 5, true)
	draw_arc(Vector2(21, -10), 11, PI * 1.05, PI * 1.95, 12, Color(0.35, 0.16, 0.04), 5, true)
	# fontane di lacrime che scendono lungo le guance e oltre
	for side in [-1.0, 1.0]:
		var stream := PackedVector2Array()
		var x0: float = 21.0 * side
		stream.append(Vector2(x0 - 7, -6))
		stream.append(Vector2(x0 + 7, -6))
		stream.append(Vector2(x0 + side * 14 + 9, 70))
		stream.append(Vector2(x0 + side * 14 - 9, 70))
		draw_colored_polygon(stream, Color(0.45, 0.78, 1.0, 0.92))
		draw_line(Vector2(x0 - 2, -2), Vector2(x0 + side * 12 - 3, 62), Color(1, 1, 1, 0.55), 2.5)
		for k in 3:
			var y := 70.0 + fmod(t * 90.0 + k * 22.0, 66.0)
			draw_circle(Vector2(x0 + side * 14 + sin(k * 2.0) * 4.0, y), 5.0 - k * 0.8, Color(0.45, 0.78, 1.0, 0.9 - (y - 70.0) / 80.0))
	# bocca spalancata che singhiozza
	var mo := 1.0 + 0.15 * sin(t * 14.0)
	draw_colored_polygon(_ellipse(Vector2(0, 24), 20, 13 * mo, 24), Color(0.4, 0.12, 0.05))
	draw_colored_polygon(_ellipse(Vector2(0, 30 * mo), 12, 5, 16, 0.0, PI), Color(0.95, 0.45, 0.5))
	draw_rect(Rect2(-12, 24 - 13 * mo, 24, 4), Color(1, 1, 1, 0.9))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


# tasto F della tastiera ("premi F per rendere omaggio")
func _f_key(c: Vector2, rot: float) -> void:
	var press := 6.0 if fmod(t, 1.2) < 0.15 else 0.0
	draw_set_transform(c, rot, Vector2.ONE)
	draw_style_box(_flat(Color(0, 0, 0, 0.45), 18), Rect2(-58, -52, 116, 116))
	draw_style_box(_flat(Color(0.55, 0.55, 0.6), 18), Rect2(-60, -60, 120, 116))
	draw_style_box(_flat(Color(0.95, 0.95, 0.97), 16), Rect2(-54, -60 + press, 108, 100 - press))
	var sz := font_b.get_string_size("F", HORIZONTAL_ALIGNMENT_LEFT, -1, 64)
	draw_string(font_b, Vector2(-sz.x * 0.5, -10 + press + font_b.get_ascent(64) * 0.5), "F", HORIZONTAL_ALIGNMENT_LEFT, -1, 64, Color(0.15, 0.15, 0.2))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	_sticker(c + Vector2(0, 110), rot * 0.5, "premi F per\nrendere omaggio", Color(0.15, 0.15, 0.18), Color.WHITE, 17)


# pollice in su dentro un cerchio verde ("approvato")
func _thumb_stamp(c: Vector2, rot: float) -> void:
	var s := 1.0 + 0.05 * sin(t * 4.0)
	draw_set_transform(c, rot, Vector2(s, s))
	draw_circle(Vector2(4, 6), 56, Color(0, 0, 0, 0.35))
	draw_circle(Vector2.ZERO, 56, Color.WHITE)
	draw_circle(Vector2.ZERO, 49, Color(0.15, 0.65, 0.28))
	var skin := Color(1.0, 0.82, 0.62)
	draw_style_box(_flat(skin, 8), Rect2(-22, -6, 40, 38))
	draw_style_box(_flat(skin, 7), Rect2(-12, -36, 16, 36))
	for k in 3:
		draw_line(Vector2(-6, 4 + k * 9), Vector2(16, 4 + k * 9), Color(0.75, 0.5, 0.35), 2)
	draw_style_box(_flat(Color(0.2, 0.3, 0.6), 4), Rect2(-34, -4, 12, 40))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	var fs := 18
	var txt := tr("LA MAMMA\nAPPROVA")
	var sz := font_b.get_multiline_string_size(txt, HORIZONTAL_ALIGNMENT_CENTER, -1, fs)
	draw_multiline_string(font_b, c + Vector2(-sz.x * 0.5, 72 + font_b.get_ascent(fs)), txt, HORIZONTAL_ALIGNMENT_CENTER, sz.x, fs, -1, Color(0.85, 1, 0.85))


# ------------------------------------------------------------ oggetti dei livelli

# telefono che squilla: "MAMMA" con il cuore, onde ai lati, vibra a scatti
func _phone(c: Vector2, s: float) -> void:
	var ringing := fmod(t, 1.4) < 0.8
	var shake := sin(t * 45.0) * 0.09 if ringing else 0.0
	draw_set_transform(c, shake - 0.1, Vector2(s, s))
	if ringing:
		for k in 3:
			var rr := 50.0 + k * 16.0 + fmod(t * 40.0, 16.0)
			draw_arc(Vector2.ZERO, rr, -0.5, 0.5, 10, Color(1, 1, 1, 0.6 - k * 0.18), 4, true)
			draw_arc(Vector2.ZERO, rr, PI - 0.5, PI + 0.5, 10, Color(1, 1, 1, 0.6 - k * 0.18), 4, true)
	draw_style_box(_flat(Color(0, 0, 0, 0.35), 14), Rect2(-32, -58, 70, 122))
	draw_style_box(_flat(Color(0.1, 0.1, 0.12), 14, Color(0.6, 0.6, 0.65), 2), Rect2(-36, -62, 72, 124))
	var scr := Rect2(-30, -50, 60, 100)
	draw_style_box(_flat(Color(0.25, 0.55, 0.95), 6), scr)
	draw_rect(Rect2(-30, 0, 60, 50), Color(0.1, 0.3, 0.75, 0.6))
	_heart(Vector2(0, -24), 11.0, Color(1, 0.3, 0.45))
	var fs := 13
	var mm := tr("MAMMA")
	var sz := font_b.get_string_size(mm, HORIZONTAL_ALIGNMENT_LEFT, -1, fs)
	draw_string(font_b, Vector2(-sz.x * 0.5, 2), mm, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color.WHITE)
	draw_circle(Vector2(-14, 32), 8, Color(0.2, 0.85, 0.35))
	draw_circle(Vector2(14, 32), 8, Color(0.95, 0.25, 0.25))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


# panino che dondola (sta per cadere dal vassoio)
func _panino(c: Vector2, s: float, rot: float) -> void:
	draw_set_transform(c, rot, Vector2(s, s))
	draw_colored_polygon(_ellipse(Vector2(4, 50), 52, 8), Color(0, 0, 0, 0.3))
	draw_style_box(_flat(Color(0.82, 0.55, 0.25), 10), Rect2(-48, 18, 96, 22))
	draw_style_box(_flat(Color(0.35, 0.2, 0.1), 8), Rect2(-50, 4, 100, 16))
	draw_colored_polygon(PackedVector2Array([Vector2(-48, 4), Vector2(48, 4), Vector2(30, 14), Vector2(10, 6), Vector2(-14, 16)]), Color(1, 0.8, 0.15))
	draw_style_box(_flat(Color(0.9, 0.2, 0.15), 6), Rect2(-44, -6, 88, 10))
	var lett := PackedVector2Array()
	for i in 13:
		lett.append(Vector2(-52 + i * 8.7, -8 + (4.0 if i % 2 == 0 else -2.0)))
	draw_polyline(lett, Color(0.35, 0.8, 0.25), 7, true)
	var top := _ellipse(Vector2(0, -10), 50, 38, 28, PI, TAU)
	var tc := PackedColorArray()
	for p in top:
		tc.append(Color(0.95, 0.65, 0.3).lerp(Color(0.75, 0.42, 0.15), clampf((p.x + 50.0) / 100.0, 0.0, 1.0)))
	draw_polygon(top, tc)
	for k in 9:
		var sp := Vector2(-30 + k * 7.5, -30 + sin(k * 1.7) * 9.0)
		draw_colored_polygon(_ellipse(sp, 3.2, 1.8, 8), Color(1, 0.96, 0.85))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _candle(c: Vector2, s: float) -> void:
	draw_set_transform(c, 0.0, Vector2(s, s))
	var fl := 1.0 + 0.12 * sin(t * 17.0) + 0.06 * sin(t * 31.0)
	for k in 5:
		draw_circle(Vector2(0, -52), 60.0 - k * 10.0, Color(1, 0.7, 0.3, 0.05 + k * 0.02))
	draw_style_box(_flat(Color(0.98, 0.93, 0.8), 4), Rect2(-12, -36, 24, 70))
	draw_colored_polygon(_ellipse(Vector2(-8, -30), 4, 10, 12), Color(1, 0.98, 0.9))
	draw_style_box(_flat(Color(0.75, 0.6, 0.25), 6), Rect2(-30, 32, 60, 12))
	draw_line(Vector2(0, -36), Vector2(0, -44), Color(0.2, 0.15, 0.1), 2)
	var fp := PackedVector2Array([Vector2(0, -44 - 30 * fl)])
	for i in 13:
		var a := float(i) / 12.0 * PI
		fp.append(Vector2(cos(a) * 9.0, -50 + sin(a) * 9.0))
	draw_colored_polygon(fp, Color(1, 0.6, 0.15))
	draw_colored_polygon(_ellipse(Vector2(0, -52), 4, 9 * fl, 12), Color(1, 0.95, 0.6))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _red_flag(c: Vector2, s: float) -> void:
	draw_set_transform(c, -0.08, Vector2(s, s))
	draw_line(Vector2(-30, -60), Vector2(-30, 70), Color(0.45, 0.3, 0.18), 6, true)
	draw_circle(Vector2(-30, -62), 5, Color(1, 0.85, 0.3))
	var top := PackedVector2Array()
	var bot := PackedVector2Array()
	for i in 11:
		var x := -30.0 + i * 8.0
		var w := sin(x * 0.12 - t * 6.0) * 5.0 * (float(i) / 10.0)
		top.append(Vector2(x, -58 + w))
		bot.append(Vector2(x, -14 + w))
	bot.reverse()
	top.append_array(bot)
	draw_colored_polygon(top, Color(0.92, 0.1, 0.12))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	var fs := 20
	var sz := font_b.get_string_size("RED FLAG?", HORIZONTAL_ALIGNMENT_LEFT, -1, fs)
	draw_string(font_b, c + Vector2(-sz.x * 0.5 + 10, 98 * s), "RED FLAG?", HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(1, 0.6, 0.6))


func _siren(c: Vector2, red_first: bool) -> void:
	var on := int(t * 4.0) % 2 == 0
	var col := Color(1, 0.15, 0.15) if on == red_first else Color(0.2, 0.45, 1.0)
	for k in 6:
		draw_circle(c, 150.0 - k * 22.0, Color(col, 0.035 + k * 0.025))
	draw_colored_polygon(_ellipse(c, 26, 22, 20, PI, TAU), col.lightened(0.3))
	draw_rect(Rect2(c.x - 30, c.y, 60, 10), Color(0.15, 0.15, 0.18))


func _stars(c: Vector2) -> void:
	for i in 5:
		var lit := fmod(t * 3.0 + i * 0.4, 2.0) < 1.5
		_star(c + Vector2((i - 2) * 46, 0), 21.0, Color(1, 0.85, 0.15) if lit else Color(1, 1, 1, 0.25), sin(t * 2.0 + i) * 0.15)
	var fs := 17
	var txt := tr("LIVELLO RICERCATO")
	var sz := font_b.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs)
	draw_string(font_b, c + Vector2(-sz.x * 0.5, 48), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(1, 0.9, 0.5))


# manifesto "RICERCATO" con la sagoma e la taglia
func _wanted(c: Vector2, rot: float) -> void:
	draw_set_transform(c, rot + sin(t * 1.3) * 0.02, Vector2.ONE)
	draw_rect(Rect2(-102, -146, 212, 300), Color(0, 0, 0, 0.4))
	draw_rect(Rect2(-108, -152, 216, 300), Color(0.9, 0.8, 0.58))
	draw_rect(Rect2(-100, -144, 200, 284), Color(0.55, 0.35, 0.15), false, 3)
	var fs := 30
	var wt := tr("RICERCATO")
	var sz := font_b.get_string_size(wt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs)
	draw_string(font_b, Vector2(-sz.x * 0.5, -104), wt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(0.55, 0.12, 0.08))
	draw_rect(Rect2(-70, -90, 140, 120), Color(0.78, 0.68, 0.5))
	draw_circle(Vector2(0, -42), 26, Color(0.25, 0.18, 0.12))
	draw_colored_polygon(_ellipse(Vector2(0, 30), 50, 40, 20, PI, TAU), Color(0.25, 0.18, 0.12))
	var q := "?"
	var qs := font_b.get_string_size(q, HORIZONTAL_ALIGNMENT_LEFT, -1, 30)
	draw_string(font_b, Vector2(-qs.x * 0.5, -32), q, HORIZONTAL_ALIGNMENT_LEFT, -1, 30, Color(0.9, 0.8, 0.58))
	var txt := tr("TAGLIA:\n1 merendina")
	var ts := font_b.get_multiline_string_size(txt, HORIZONTAL_ALIGNMENT_CENTER, -1, 18)
	draw_multiline_string(font_b, Vector2(-ts.x * 0.5, 50 + font_b.get_ascent(18)), txt, HORIZONTAL_ALIGNMENT_CENTER, ts.x, 18, -1, Color(0.3, 0.18, 0.08))
	draw_circle(Vector2(0, -140), 5, Color(0.7, 0.1, 0.1))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _coffee(c: Vector2, s: float) -> void:
	draw_set_transform(c, 0.0, Vector2(s, s))
	for k in 3:
		var st := PackedVector2Array()
		for i in 10:
			var y := -44.0 - i * 7.0
			st.append(Vector2(-14 + k * 14 + sin(y * 0.12 + t * 3.0 + k) * 5.0, y))
		draw_polyline(st, Color(1, 1, 1, 0.45), 3, true)
	draw_colored_polygon(_ellipse(Vector2(0, 38), 48, 9), Color(0.9, 0.9, 0.92))
	draw_arc(Vector2(34, -4), 15, -PI * 0.5, PI * 0.5, 16, Color(0.95, 0.95, 0.97), 7, true)
	draw_colored_polygon(PackedVector2Array([Vector2(-34, -38), Vector2(34, -38), Vector2(28, 30), Vector2(-28, 30)]), Color(0.97, 0.97, 0.99))
	draw_colored_polygon(_ellipse(Vector2(0, -38), 34, 7), Color(0.4, 0.22, 0.1))
	var fs := 14
	var txt := tr("caffe' n.7")
	var sz := font_b.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs)
	draw_string(font_b, Vector2(-sz.x * 0.5, 2), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(0.15, 0.3, 0.6))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


# ciabatta di pile rosa che gira in volo, con le righe di movimento
func _slipper(c: Vector2, s: float, spin: float) -> void:
	for k in 4:
		var y := -30.0 + k * 20.0
		draw_line(c + Vector2(-70 - k * 6, y), c + Vector2(-120 - k * 10, y), Color(1, 1, 1, 0.5 - k * 0.08), 4, true)
	draw_set_transform(c, spin, Vector2(s, s))
	draw_colored_polygon(_ellipse(Vector2(3, 5), 28, 58), Color(0, 0, 0, 0.3))
	draw_colored_polygon(_ellipse(Vector2.ZERO, 28, 58), Color(0.45, 0.2, 0.25))
	draw_colored_polygon(_ellipse(Vector2.ZERO, 24, 54), Color(1, 0.62, 0.75))
	draw_style_box(_flat(Color(1, 0.45, 0.62), 12), Rect2(-30, -40, 60, 38))
	for k in 6:
		draw_circle(Vector2(-22 + k * 9, -40 + sin(k * 2.1) * 3.0), 6, Color(1, 0.55, 0.7))
	draw_circle(Vector2(0, -22), 9, Color(1, 0.95, 0.97))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


# barra del boss in alto, come nei videogiochi
func _boss_bar(nm: String = "LA MAMMA, Distruttrice di Ciabatte", bar_col: Color = Color(0.85, 0.08, 0.1)) -> void:
	nm = tr(nm)
	var r := Rect2(390, 22, 500, 22)
	var fs := 16
	var sz := font_b.get_string_size(nm, HORIZONTAL_ALIGNMENT_LEFT, -1, fs)
	draw_string(font_b, Vector2(640 - sz.x * 0.5, 16), nm, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(1, 0.85, 0.6))
	draw_rect(r.grow(3), Color(0, 0, 0, 0.7))
	draw_rect(r, Color(0.25, 0.05, 0.05))
	var fill := Rect2(r.position, Vector2(r.size.x * (0.985 + 0.015 * sin(t * 6.0)), r.size.y))
	draw_rect(fill, bar_col)
	draw_rect(Rect2(r.position, Vector2(fill.size.x, 7)), Color(1, 0.4, 0.4, 0.6))
	for i in 9:
		draw_line(Vector2(r.position.x + (i + 1) * 50.0, r.position.y), Vector2(r.position.x + (i + 1) * 50.0, r.end.y), Color(0, 0, 0, 0.35), 2)
	draw_rect(r.grow(3), Color(1, 0.8, 0.45), false, 2)
	var hp := "HP 9999/9999"
	var hs := font_b.get_string_size(hp, HORIZONTAL_ALIGNMENT_LEFT, -1, 14)
	draw_string(font_b, Vector2(r.end.x - hs.x - 6, r.position.y + 17), hp, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color.WHITE)


# ------------------------------------------------------------ livelli 6-10

# la borsetta della zia (coccodrillo finto, fermaglio d'oro), che dondola
func _handbag(c: Vector2, s: float, rot: float) -> void:
	draw_set_transform(c, rot, Vector2.ONE * s)
	draw_arc(Vector2(0, -38), 30, PI, TAU, 24, Color(0.25, 0.06, 0.09), 9.0)
	draw_colored_polygon(PackedVector2Array([Vector2(-58, -30), Vector2(58, -30), Vector2(66, 40), Vector2(-66, 40)]), Color(0.45, 0.12, 0.16))
	for i in 5:
		for j in 3:
			draw_circle(Vector2(-44 + i * 22 + (j % 2) * 11, -14 + j * 18), 6.0, Color(0.36, 0.09, 0.13))
	draw_colored_polygon(PackedVector2Array([Vector2(-58, -30), Vector2(58, -30), Vector2(48, 2), Vector2(-48, 2)]), Color(0.38, 0.1, 0.14))
	draw_rect(Rect2(-11, -6, 22, 14), Color(0.98, 0.78, 0.3))
	draw_rect(Rect2(-11, -6, 22, 4), Color(1, 0.95, 0.7))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _eagle(c: Vector2, s: float) -> void:
	var flap := sin(t * 6.0) * 0.5
	var col := Color(0.32, 0.2, 0.12)
	for sx in [-1.0, 1.0]:
		var w := PackedVector2Array([c + Vector2(sx * 12, -4) * s, c + Vector2(sx * 60, -30 - flap * 40) * s, c + Vector2(sx * 95, -10 - flap * 60) * s,
			c + Vector2(sx * 70, 4 - flap * 30) * s, c + Vector2(sx * 40, 6) * s, c + Vector2(sx * 12, 10) * s])
		draw_colored_polygon(w, col)
	draw_colored_polygon(_ellipse(c, 22 * s, 13 * s), col)
	draw_colored_polygon(_ellipse(c + Vector2(0, -16) * s, 12 * s, 11 * s), Color(0.96, 0.95, 0.9))
	draw_colored_polygon(PackedVector2Array([c + Vector2(-5, -12) * s, c + Vector2(5, -12) * s, c + Vector2(0, -2) * s]), Color(1, 0.75, 0.1))
	draw_circle(c + Vector2(-5, -19) * s, 2.2 * s, Color.BLACK)
	draw_circle(c + Vector2(5, -19) * s, 2.2 * s, Color.BLACK)
	draw_line(c + Vector2(-10, -25) * s, c + Vector2(-2, -21) * s, Color.BLACK, 2.5 * s)
	draw_line(c + Vector2(10, -25) * s, c + Vector2(2, -21) * s, Color.BLACK, 2.5 * s)
	draw_colored_polygon(PackedVector2Array([c + Vector2(-10, 10) * s, c + Vector2(10, 10) * s, c + Vector2(0, 30) * s]), Color(0.96, 0.95, 0.9))


func _coffin(c: Vector2, s: float) -> void:
	var pts := PackedVector2Array([c + Vector2(-30, -78) * s, c + Vector2(30, -78) * s, c + Vector2(50, -30) * s, c + Vector2(36, 78) * s,
		c + Vector2(-36, 78) * s, c + Vector2(-50, -30) * s])
	var sh := PackedVector2Array()
	for p in pts:
		sh.append(p + Vector2(6, 8))
	draw_colored_polygon(sh, Color(0, 0, 0, 0.4))
	draw_colored_polygon(pts, Color(0.42, 0.24, 0.12))
	draw_polyline(pts + PackedVector2Array([pts[0]]), Color(0.85, 0.65, 0.3), 4 * s, true)
	draw_rect(Rect2(c + Vector2(-5, -50) * s, Vector2(10, 62) * s), Color(0.9, 0.75, 0.35))
	draw_rect(Rect2(c + Vector2(-22, -32) * s, Vector2(44, 10) * s), Color(0.9, 0.75, 0.35))
	var fs := int(18 * s)
	var w := font_b.get_string_size("R.I.P.", 0, -1, fs).x
	draw_string(font_b, c + Vector2(-w / 2, 52 * s), "R.I.P.", HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(0.95, 0.85, 0.6))
	for i in 3:
		var fl := c + Vector2(-26 + i * 26, -70) * s
		_heart(fl, 7 * s, Color(1, 0.95, 0.95))


func _laptop(c: Vector2, s: float) -> void:
	var scr := Rect2(c + Vector2(-80, -70) * s, Vector2(160, 100) * s)
	draw_style_box(_flat(Color(0, 0, 0, 0.4), int(8 * s)), Rect2(scr.position + Vector2(6, 8), scr.size + Vector2(0, 26 * s)))
	draw_style_box(_flat(Color(0.75, 0.76, 0.8), int(8 * s)), scr.grow(6 * s))
	draw_rect(scr, Color(0.1, 0.11, 0.14))
	for j in 2:
		for i in 3:
			var tr := Rect2(scr.position + Vector2(6 + i * 51, 6 + j * 46) * s, Vector2(46, 41) * s)
			var tc: Color = [Color(0.35, 0.3, 0.25), Color(0.05, 0.05, 0.06), Color(0.45, 0.7, 0.95), Color(0.5, 0.45, 0.4), Color(0.25, 0.25, 0.3), Color(0.4, 0.33, 0.3)][j * 3 + i]
			draw_rect(tr, tc)
			if j * 3 + i != 1:
				draw_circle(tr.get_center() + Vector2(0, -2) * s, 8 * s, Color(0.95, 0.75, 0.62))
			if j * 3 + i == int(t * 0.8) % 6:
				draw_rect(tr, Color(0.3, 0.95, 0.45), false, 2.5 * s)
	draw_colored_polygon(PackedVector2Array([c + Vector2(-92, 30) * s, c + Vector2(92, 30) * s, c + Vector2(105, 46) * s, c + Vector2(-105, 46) * s]), Color(0.65, 0.66, 0.7))
	# microfono barrato
	var m := c + Vector2(70, -70) * s
	draw_circle(m, 18 * s, Color(0.9, 0.2, 0.2))
	draw_rect(Rect2(m + Vector2(-4, -10) * s, Vector2(8, 14) * s), Color.WHITE)
	draw_line(m + Vector2(-10, -10) * s, m + Vector2(10, 10) * s, Color.WHITE, 3 * s)


func _traffic_light(c: Vector2, s: float) -> void:
	var r := Rect2(c + Vector2(-32, -90) * s, Vector2(64, 170) * s)
	draw_style_box(_flat(Color(0, 0, 0, 0.4), int(14 * s)), Rect2(r.position + Vector2(6, 8), r.size))
	draw_style_box(_flat(Color(0.12, 0.13, 0.12), int(14 * s), Color(0.3, 0.3, 0.3), 3), r)
	var ph := int(t * 0.9) % 3
	var cols := [Color(1, 0.2, 0.15), Color(1, 0.75, 0.1), Color(0.2, 1, 0.35)]
	for i in 3:
		var on := i == (2 - ph)
		var cc: Color = cols[i]
		if on:
			draw_circle(c + Vector2(0, -55 + i * 52) * s, 30 * s, Color(cc, 0.25))
		draw_circle(c + Vector2(0, -55 + i * 52) * s, 20 * s, cc if on else cc * 0.25 + Color(0, 0, 0, 0.75))


func _tooth(c: Vector2, s: float) -> void:
	# un dente col trapano che gli punta contro
	var pts := PackedVector2Array([Vector2(-40, -45), Vector2(40, -45), Vector2(46, -10), Vector2(34, 20), Vector2(26, 60), Vector2(12, 60), Vector2(4, 25),
		Vector2(-4, 25), Vector2(-12, 60), Vector2(-26, 60), Vector2(-34, 20), Vector2(-46, -10)])
	var p := PackedVector2Array()
	for q in pts:
		p.append(c + q * s + Vector2(sin(t * 20.0), 0) * 1.5)
	draw_colored_polygon(p, Color(0.98, 0.98, 0.96))
	draw_polyline(p + PackedVector2Array([p[0]]), Color(0.2, 0.25, 0.3), 4.0 * s, true)
	draw_colored_polygon(_ellipse(c + Vector2(-14, -16) * s, 5 * s, 7 * s), Color(0.1, 0.1, 0.18))
	draw_colored_polygon(_ellipse(c + Vector2(14, -16) * s, 5 * s, 7 * s), Color(0.1, 0.1, 0.18))
	draw_arc(c + Vector2(0, 8) * s, 10 * s, PI + 0.3, TAU - 0.3, 12, Color(0.1, 0.1, 0.18), 3 * s)
	var d := c + Vector2(60, -60) * s
	draw_line(d, d + Vector2(-26, 26) * s, Color(0.75, 0.78, 0.82), 9 * s)
	draw_line(d + Vector2(-26, 26) * s, d + Vector2(-38, 38) * s, Color(0.95, 0.95, 0.95), 3 * s)
	_sparkle(d + Vector2(-42, 42) * s, 9 * s, t * 9.0)


func _flame(c: Vector2, s: float) -> void:
	var k := 1.0 + 0.06 * sin(t * 11.0)
	draw_colored_polygon(PackedVector2Array([c + Vector2(0, -70) * s * k, c + Vector2(38, 0) * s, c + Vector2(28, 40) * s, c + Vector2(0, 52) * s, c + Vector2(-28, 40) * s, c + Vector2(-38, 0) * s]), Color(1.0, 0.45, 0.08))
	draw_colored_polygon(PackedVector2Array([c + Vector2(0, -30) * s * k, c + Vector2(20, 10) * s, c + Vector2(0, 46) * s, c + Vector2(-20, 10) * s]), Color(1.0, 0.9, 0.4))
	draw_rect(Rect2(c + Vector2(-34, 50) * s, Vector2(68, 30) * s), Color(0.8, 0.1, 0.1))


func _big_p(c: Vector2, s: float) -> void:
	draw_circle(c, 62 * s, Color(0.95, 0.85, 0.75))
	draw_string(ThemeDB.fallback_font, c + Vector2(-26, 32) * s, "P", HORIZONTAL_ALIGNMENT_LEFT, -1, int(96 * s), Color(0.7, 0.12, 0.1))
	var e := fposmod(t * 0.5, 1.0)
	draw_line(c + Vector2(-50, 30) * s, c + Vector2(-50 + 100 * e, 30 - 60 * e) * s, Color(1, 1, 1, 0.9), 6 * s)


func _halo(c: Vector2, s: float) -> void:
	draw_arc(c + Vector2(0, -40) * s, 46 * s, 0, TAU, 40, Color(1, 0.85, 0.3, 0.35), 18 * s, true)
	draw_arc(c + Vector2(0, -40) * s, 46 * s, 0, TAU, 40, Color(1, 0.88, 0.35), 8 * s, true)
	draw_circle(c + Vector2(0, 30) * s, 34 * s, Color(1, 0.97, 0.9))
	for k in 8:
		var a := float(k) / 8.0 * TAU + t
		draw_line(c + Vector2(cos(a), sin(a)) * 70 * s, c + Vector2(cos(a), sin(a)) * 86 * s, Color(1, 0.9, 0.5, 0.7), 3 * s)
	_sparkle(c + Vector2(50, -70) * s, 10 * s, t * 4.0)


func _ghost(c: Vector2, s: float) -> void:
	var p := PackedVector2Array()
	for i in 17:
		var a := PI + float(i) / 16.0 * PI
		p.append(c + Vector2(cos(a) * 44, -20 + sin(a) * 50) * s)
	for i in 7:
		var x := 44.0 - float(i) * (88.0 / 6.0)
		p.append(c + Vector2(x, 52 + (8.0 if i % 2 == 0 else -6.0) + sin(t * 4.0 + i) * 3.0) * s)
	draw_colored_polygon(p, Color(0.95, 0.96, 1.0, 0.95))
	draw_colored_polygon(_ellipse(c + Vector2(-14, -22) * s, 6 * s, 9 * s), Color(0.1, 0.1, 0.18))
	draw_colored_polygon(_ellipse(c + Vector2(14, -22) * s, 6 * s, 9 * s), Color(0.1, 0.1, 0.18))
	draw_colored_polygon(_ellipse(c + Vector2(0, 0) * s, 8 * s, 5 * s), Color(0.1, 0.1, 0.18))
	draw_arc(c + Vector2(0, -84) * s, 26 * s, 0, TAU, 32, Color(1, 0.85, 0.3), 6 * s, true)
	_sparkle(c + Vector2(40, -80) * s, 10 * s, t * 4.0)
