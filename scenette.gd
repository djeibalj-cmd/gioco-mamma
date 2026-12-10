extends Control
# Scenetta a fumetto prima di ogni livello: il livello resta fermo, le battute arrivano una
# alla volta (testo che si scrive lettera per lettera), INVIO / clic avanti, ESC salta.
# Si vede solo la prima volta per partita: con RIPROVA si riparte subito.
# La crea e la comanda hud3d.gd (_input): quando finisce, l'HUD "preme" INVIO per il livello.

# chi parla: colore, sigla nel tondino, lato (i personaggi a sinistra, tu a destra), foto della mamma
const PERSONE := {
	"Tu": {"col": Color(0.35, 0.62, 1.0), "sigla": "TU", "lato": 1},
	"Mamma": {"col": Color(1.0, 0.55, 0.72), "foto": "arrabbiata"},
	"Mamma ": {"col": Color(1.0, 0.55, 0.72), "foto": "felice"},
	"Giulia": {"col": Color(0.95, 0.35, 0.5), "sigla": "G"},
	"Il titolare": {"col": Color(0.85, 0.55, 0.2), "sigla": "T"},
	"Carabiniere": {"col": Color(0.2, 0.3, 0.75), "sigla": "C"},
	"La selezionatrice": {"col": Color(0.3, 0.45, 0.85), "sigla": "S"},
	"Il presentatore": {"col": Color(0.95, 0.6, 0.2), "sigla": "P"},
	"Il prete": {"col": Color(0.45, 0.35, 0.6), "sigla": "D"},
	"Il capo": {"col": Color(0.25, 0.55, 0.95), "sigla": "C"},
	"Un collega": {"col": Color(0.4, 0.75, 0.6), "sigla": "G"},
	"L'esaminatore": {"col": Color(0.5, 0.7, 0.95), "sigla": "E"},
	"Il notaio": {"col": Color(0.55, 0.5, 0.45), "sigla": "N"},
	"Zia Carmela": {"col": Color(0.65, 0.3, 0.85), "sigla": "Z"},
	"San Pietro": {"col": Color(1.0, 0.85, 0.35), "sigla": "SP"},
	"Il dentista": {"col": Color(0.3, 0.8, 0.8), "sigla": "D"},
	"Nonno Virgilio": {"col": Color(1.0, 0.75, 0.4), "sigla": "V"},
	"Lucifero": {"col": Color(0.9, 0.18, 0.12), "sigla": "L"},
	"L'Archivista": {"col": Color(0.6, 0.6, 0.75), "sigla": "A"},
}

const BATTUTE := {
	"cameriere3d": [
		["Il titolare", "Tavolo 12, il panino. Se cade, lo paghi tu. Se cade la mancia, ti licenzio."],
		["Tu", "Tranquillo capo. Mano ferma, nervi d'acciaio."],
		["Mamma ", "Amore, sei al lavoro? Rispondi un attimo, che ti devo chiedere una cosa importantissima."],
		["Tu", "...Mamma, ho un vassoio in mano."],
	],
	"appuntamento3d": [
		["Giulia", "Finalmente! Allora... raccontami qualcosa di te."],
		["Tu", "Beh, sono uno indipendente. Vivo da solo, ho la mia vita, le mie cose..."],
		["Mamma ", "AMORE! Hai messo la canottiera? Ti ho lasciato la lasagna in frigo!"],
		["Giulia", "...Chi era?"],
	],
	"fuga3d": [
		["Carabiniere", "ALT! Fermo! Fermati subito!"],
		["Tu", "Non mi prenderete mai!"],
		["Mamma ", "Tesoro, sento delle sirene. Dove sei? Hai mangiato?"],
	],
	"colloquio3d": [
		["La selezionatrice", "Benvenuto al Gruppo Vettori. Cerchiamo una persona giovane, dinamica, con quindici anni di esperienza."],
		["Tu", "Sono la persona giusta. Totalmente indipendente."],
		["Mamma ", "Amore, gliel'hai detto che sai usare Excel? Diglielo! DIGLIELO!"],
	],
	"mamma3d": [
		["Mamma", "CHI HA ROTTO IL VASO DELLA NONNA?!"],
		["Tu", "Il... gatto?"],
		["Mamma", "NOI NON ABBIAMO UN GATTO."],
		["Mamma", "Vieni qua. VIENI QUA SUBITO!"],
	],
	"funambolo3d": [
		["Il presentatore", "Signore e signori: la traversata piu' pericolosa d'Europa! Ottocento metri di vuoto!"],
		["Tu", "Concentrazione. Respiro. Niente puo' distrarmi."],
		["Mamma ", "Amore, ti disturbo? Ti chiamo solo un attimino."],
	],
	"funerale3d": [
		["Il prete", "Siamo qui riuniti per dare l'ultimo saluto al caro zio Gino..."],
		["Tu", "Non ridere. Non ridere. Non ridere."],
		["Mamma ", "(sottovoce) Amore, hai visto il cappello della zia Carmela? Sembra un piccione."],
	],
	"call3d": [
		["Il capo", "Buongiorno a tutti. Oggi una call velocissima. Tre ore, non di piu'."],
		["Un collega", "Scusate, non vi sento. Mi sentite? MI SENTITE?"],
		["Mamma ", "Amore, sei al computer? Gia' che ci sei mi stampi la ricetta della parmigiana?"],
	],
	"patente3d": [
		["L'esaminatore", "Buongiorno. Ho bocciato sua madre nel 1989. E suo padre sei volte."],
		["Tu", "Ah. Ottimo inizio."],
		["L'esaminatore", "Prego, parta. E che Dio ce la mandi buona."],
		["Mamma ", "AMORE, SONO IN VIVAVOCE? Saluta l'esaminatore! E metti la freccia!"],
	],
	"eredita3d": [
		["Il notaio", "Lo zio Gino ha lasciato tutto... a chi arriva prima."],
		["Zia Carmela", "Spostati, nipote. Io ho la borsetta. E non ho paura di usarla."],
		["Mamma ", "Amore, prendi il servizio di piatti buono! Quello col bordo d'oro!"],
	],
	"aldila3d": [
		["San Pietro", "Benvenuto nell'Aldila'. Sei morto, ma ci manca personale."],
		["Tu", "Quindi... lavoro anche da morto?"],
		["San Pietro", "Sportello Anime. Paradiso a sinistra, Inferno a destra. E leggi bene il decreto."],
		["Mamma ", "Amore, mi hanno detto che sei morto. Ma almeno hai mangiato?"],
	],
	"dentista3d": [
		["Il dentista", "Buongiorno! Sua madre viene da me da trent'anni. Mi parla tanto di lei."],
		["Tu", "Ah si'? E cosa dice?"],
		["Il dentista", "Bene. Apra. Di piu'. Ecco. Ora non si muova per un'ora."],
		["Mamma ", "Sei dal dentista? Chiedigli se fa lo sconto alla zia."],
	],
	"inferno3d": [
		["Nonno Virgilio", "Nel mezzo del cammin di nostra vita... tua madre ha chiamato me. Sono morto nel 1987, ma per lei ci sono sempre."],
		["Tu", "Nonno?! Ma dove siamo?"],
		["Nonno Virgilio", "All'Inferno, figliolo. Si scende. Schiva le pene e raccogli i lumini."],
		["Mamma ", "Amore, copriti. Che laggiu' fa caldo, poi sudi e prendi freddo."],
	],
	"lucifero3d": [
		["Lucifero", "Ah. Sei tu. Tua madre mi ha chiamato sette volte per sapere se eri arrivato."],
		["Tu", "...Scusa."],
		["Lucifero", "Ha chiesto se qui si mangia. E' l'INFERNO, signora."],
		["Mamma ", "Amore, se quello li' ti tratta male, ti mando una ciabatta."],
	],
	"purgatorio3d": [
		["Nonno Virgilio", "Su, figliolo. Si sale. Hai 7 PECCATI: ogni risposta giusta all'angelo, uno in meno."],
		["Nonno Virgilio", "Sbagli? Schiaffo divino e si ricomincia da capo."],
		["Tu", "Non c'e' un ascensore?"],
		["Nonno Virgilio", "C'era. L'hanno chiuso per lavori nel 1300."],
		["Mamma ", "Amore, sali piano. E gia' che ci sei porta su la spesa."],
	],
	"archivista3d": [
		["L'Archivista", "Fermo li'. Ho qui il registro delle tue colpe. Volume primo... di trecento."],
		["Tu", "TRECENTO?!"],
		["L'Archivista", "Chiamate perse della mamma: quattromiladodici. Cominciamo."],
		["Mamma ", "Amore, chi e' quel signore? Digli che sei un bravo ragazzo."],
	],
	"paradiso3d": [
		["Nonno Virgilio", "Qui mi fermo, figliolo. In Paradiso non mi fanno entrare: ho ancora delle multe da pagare."],
		["Tu", "E adesso chi mi guida?"],
		["Mamma ", "Io, amore. Ti guido io. Come sempre. Ti aspetto in cima."],
	],
	"mamma_boss3d": [
		["Mamma", "Finalmente. Sei arrivato. In ritardo, come sempre."],
		["Tu", "Mamma, ho attraversato l'Inferno, il Purgatorio e sette pianeti!"],
		["Mamma", "E non hai chiamato. NEMMENO UNA VOLTA."],
		["Mamma", "Vieni qua. Che ti devo dire una cosa."],
	],
}

const Forme := preload("res://forme.gd")
const W := 1280.0
const H := 720.0
const LARGO := 760.0
const VEL := 48.0             # lettere al secondo

var font_b: Font
var font_m: Font
var photos: Dictionary = {}
var attiva := false
var finita := false
var battute: Array = []
var idx := -1
var lettere := 0.0
var righe: Array = []          # [Control riga, Label testo, totale lettere]
var fondo: TextureRect
var aiuto: Label
var t := 0.0
var blip_t := 0.0
var auto := false               # true: niente pausa, le battute vanno avanti da sole
var attesa := 0.0


static func ha(scena: String) -> bool:
	if not BATTUTE.has(scena):
		return false
	# i test automatici (screenshot, bot, trailer) partono subito
	var m := OS.get_environment("SHOT_MODE")
	if m != "" and m != "scenetta":
		return false
	var viste: Dictionary = Engine.get_meta("scenette_viste", {})
	return not viste.has(scena)


static func segna_vista(scena: String) -> void:
	var viste: Dictionary = Engine.get_meta("scenette_viste", {})
	viste[scena] = true
	Engine.set_meta("scenette_viste", viste)


func _ready() -> void:
	size = Vector2(W, H)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false


func avvia(scena: String, senza_pausa: bool = false) -> void:
	auto = senza_pausa
	attesa = 0.0
	# senza pausa: un po' piu' piccole, ancorate in basso al centro
	pivot_offset = Vector2(W * 0.5, H)
	scale = Vector2(0.82, 0.82) if auto else Vector2.ONE
	battute = BATTUTE[scena]
	segna_vista(scena)
	attiva = true
	finita = false
	visible = true
	idx = -1
	t = 0.0
	for c in get_children():
		c.queue_free()
	righe.clear()
	# scuro solo in basso (dove stanno i fumetti), sopra si vede ancora il livello
	fondo = TextureRect.new()
	var gr := Gradient.new()
	gr.offsets = PackedFloat32Array([0.0, 0.4, 0.72, 1.0])
	gr.colors = PackedColorArray([Color(0.02, 0.015, 0.03, 0.1), Color(0.02, 0.015, 0.03, 0.3), Color(0.02, 0.015, 0.03, 0.78), Color(0.02, 0.015, 0.03, 0.9)])
	var gt := GradientTexture2D.new()
	gt.gradient = gr
	gt.fill_from = Vector2(0, 0)
	gt.fill_to = Vector2(0, 1)
	gt.width = 4
	gt.height = 256
	fondo.texture = gt
	fondo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	fondo.stretch_mode = TextureRect.STRETCH_SCALE
	fondo.size = Vector2(W, H)
	fondo.modulate.a = 0.0
	fondo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(fondo)
	create_tween().tween_property(fondo, "modulate:a", 0.55 if auto else 1.0, 0.25)
	aiuto = Label.new()
	aiuto.text = tr("INVIO / CLIC  avanti        ESC  salta")
	aiuto.add_theme_font_override("font", font_b)
	aiuto.add_theme_font_size_override("font_size", 15)
	aiuto.add_theme_color_override("font_color", Color(1, 0.93, 0.82, 0.75))
	aiuto.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	aiuto.size = Vector2(W, 24)
	aiuto.position = Vector2(0, H - 44)
	add_child(aiuto)
	if auto:
		aiuto.visible = false
	else:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_prossima()


# true quando ha finito (l'HUD fa partire il livello)
func tasto(avanti: bool) -> bool:
	if not avanti:
		_chiudi()
		return true
	if idx >= 0 and idx < righe.size() and lettere < float(righe[idx][2]):
		lettere = float(righe[idx][2])     # prima pressione: completa la frase
		(righe[idx][1] as Label).visible_characters = -1
		return false
	if idx >= battute.size() - 1:
		_chiudi()
		return true
	_prossima()
	return false


func _chiudi() -> void:
	attiva = false
	finita = true
	var tw := create_tween()
	tw.tween_property(self, "modulate:a", 0.0, 0.18)
	tw.tween_callback(func() -> void:
		visible = false
		modulate.a = 1.0)


func _prossima() -> void:
	idx += 1
	lettere = 0.0
	var b: Array = battute[idx]
	var chi: String = b[0]
	var info: Dictionary = PERSONE.get(chi, {"col": Color(0.8, 0.8, 0.8), "sigla": "?"})
	var riga := _riga(chi.strip_edges(), tr(b[1]), info)
	add_child(riga[0])
	righe.append(riga)
	# le battute vecchie salgono e si spengono, la nuova entra da sotto con un piccolo rimbalzo
	var y := H - 54.0
	for i in range(righe.size() - 1, -1, -1):
		var r: Control = righe[i][0]
		var alt: float = r.size.y
		var dest := y - alt
		y = dest - 16.0
		var vecchia := righe.size() - 1 - i
		var a := 1.0 if vecchia == 0 else (0.5 if vecchia == 1 else (0.22 if vecchia == 2 else 0.0))
		if auto and vecchia > 0:
			a = 0.35 if vecchia == 1 else 0.0
		if i == righe.size() - 1:
			r.position.y = dest + 40.0
			r.modulate.a = 0.0
			r.scale = Vector2(0.92, 0.92)
			var tw := create_tween().set_parallel(true)
			tw.tween_property(r, "position:y", dest, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			tw.tween_property(r, "modulate:a", 1.0, 0.15)
			tw.tween_property(r, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		else:
			var tw2 := create_tween().set_parallel(true)
			tw2.tween_property(r, "position:y", dest, 0.22).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
			tw2.tween_property(r, "modulate:a", a, 0.22)


func _riga(chi: String, testo: String, info: Dictionary) -> Array:
	var dx := int(info.get("lato", 0)) == 1
	var col: Color = info["col"]
	var r := Control.new()
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var tondo := 74.0
	var bx := (W - LARGO) * 0.5
	# testo: misuro quante righe servono
	var lab := Label.new()
	lab.text = testo
	lab.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lab.add_theme_font_override("font", font_m)
	lab.add_theme_font_size_override("font_size", 21)
	lab.add_theme_color_override("font_color", Color(0.15, 0.09, 0.05))
	lab.add_theme_constant_override("line_spacing", 2)
	lab.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	var tw := LARGO - tondo - 22.0 - 44.0
	lab.size = Vector2(tw, 10)
	# altezza misurata col font (il Label fuori dalla scena non sa ancora andare a capo)
	var th := font_m.get_multiline_string_size(testo, HORIZONTAL_ALIGNMENT_LEFT, tw - 6.0, 21).y + 4.0
	var bh := th + 34.0
	var alt := maxf(bh + 14.0, tondo + 6.0)
	r.size = Vector2(W, alt)
	r.pivot_offset = Vector2(W * 0.5, alt * 0.5)
	r.position = Vector2(0, 0)
	# fumetto
	var fx := bx + (0.0 if dx else tondo + 22.0)
	var fumetto := Fumetto.new()
	fumetto.position = Vector2(fx, 14)
	fumetto.size = Vector2(LARGO - tondo - 22.0, bh)
	fumetto.coda_dx = dx
	fumetto.col = col
	r.add_child(fumetto)
	lab.position = Vector2(fx + 22.0, 14 + 18.0)
	lab.size = Vector2(tw, th)
	lab.visible_characters = 0
	r.add_child(lab)
	# nome sopra il fumetto
	var nome := Label.new()
	nome.text = tr(chi).to_upper()
	nome.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	nome.add_theme_font_override("font", font_b)
	nome.add_theme_font_size_override("font_size", 14)
	nome.add_theme_color_override("font_color", Color(1, 1, 1))
	var st := StyleBoxFlat.new()
	st.bg_color = col.darkened(0.15)
	st.border_color = Color(0.13, 0.07, 0.04)
	st.set_border_width_all(2)
	st.set_corner_radius_all(9)
	st.content_margin_left = 12
	st.content_margin_right = 12
	nome.add_theme_stylebox_override("normal", st)
	r.add_child(nome)
	nome.reset_size()
	nome.position = Vector2(fx + 18.0 if not dx else fx + fumetto.size.x - 18.0 - nome.size.x, 0)
	# tondino di chi parla
	var faccia := Faccia.new()
	faccia.size = Vector2(tondo, tondo)
	faccia.position = Vector2(bx + LARGO - tondo if dx else bx, 14 + bh * 0.5 - tondo * 0.5)
	faccia.col = col
	faccia.sigla = str(info.get("sigla", ""))
	faccia.font_b = font_b
	if info.has("foto") and photos.has(info["foto"]):
		faccia.foto = photos[info["foto"]]
	r.add_child(faccia)
	return [r, lab, testo.length()]


func _process(delta: float) -> void:
	if not attiva:
		return
	t += delta
	if idx < 0 or idx >= righe.size():
		return
	var tot: int = righe[idx][2]
	if lettere < tot:
		var prima := int(lettere)
		lettere = minf(float(tot), lettere + delta * VEL)
		(righe[idx][1] as Label).visible_characters = int(lettere)
		blip_t -= delta
		if int(lettere) > prima and blip_t <= 0.0:
			blip_t = 0.06
			var mamma := str(battute[idx][0]).begins_with("Mamma")
			Forme.sfx(self, "hover.wav", -24.0 if auto else -17.0, randf_range(1.25, 1.45) if mamma else randf_range(0.85, 1.05))
	# senza pausa: tempo per leggere, poi la battuta dopo da sola
	if auto and lettere >= tot:
		attesa += delta
		if attesa >= 1.5 + tot * 0.035:
			attesa = 0.0
			if idx >= battute.size() - 1:
				_chiudi()
			else:
				_prossima()
		return
	# "avanti" che pulsa quando la frase e' finita
	aiuto.modulate.a = 0.55 + 0.45 * absf(sin(t * 3.0)) if lettere >= tot else 0.6


class Fumetto extends Control:
	var coda_dx := false
	var col := Color.WHITE

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var ink := Color(0.13, 0.07, 0.04)
		var carta := Color(1.0, 0.965, 0.89)
		var r := Rect2(Vector2.ZERO, size)
		# ombra
		var sh := StyleBoxFlat.new()
		sh.bg_color = Color(0, 0, 0, 0.45)
		sh.set_corner_radius_all(18)
		draw_style_box(sh, Rect2(r.position + Vector2(5, 6), r.size))
		# coda del fumetto verso chi parla
		var cy := size.y * 0.5
		var punta := Vector2(size.x + 20.0, cy + 6.0) if coda_dx else Vector2(-20.0, cy + 6.0)
		var b1 := Vector2(size.x - 2.0, cy - 12.0) if coda_dx else Vector2(2.0, cy - 12.0)
		var b2 := Vector2(size.x - 2.0, cy + 12.0) if coda_dx else Vector2(2.0, cy + 12.0)
		draw_colored_polygon(PackedVector2Array([b1 + Vector2(0, -3), punta + Vector2(3 if coda_dx else -3, 0), b2 + Vector2(0, 3)]), ink)
		var sb := StyleBoxFlat.new()
		sb.bg_color = carta
		sb.border_color = ink
		sb.set_border_width_all(3)
		sb.set_corner_radius_all(18)
		draw_style_box(sb, r)
		draw_colored_polygon(PackedVector2Array([b1 + Vector2(-4 if coda_dx else 4, 0), punta, b2 + Vector2(-4 if coda_dx else 4, 0)]), carta)
		# filo colorato del personaggio sul bordo
		draw_rect(Rect2(Vector2(14, size.y - 7), Vector2(size.x - 28, 3)), Color(col, 0.55))


class Faccia extends Control:
	var col := Color.WHITE
	var sigla := ""
	var foto: Texture2D
	var font_b: Font

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var c := size * 0.5
		var r := size.x * 0.5
		draw_circle(c + Vector2(3, 4), r, Color(0, 0, 0, 0.45))
		draw_circle(c, r, Color(0.13, 0.07, 0.04))
		draw_circle(c, r - 3.0, Color.WHITE)
		if foto != null:
			# foto ritagliata a cerchio: tanti spicchi di triangoli con le coordinate della texture
			var pts := PackedVector2Array()
			var uvs := PackedVector2Array()
			var n := 40
			var rr := r - 6.0
			var ts := foto.get_size()
			var lato := minf(ts.x, ts.y)
			var off := (ts - Vector2(lato, lato)) * 0.5
			for i in n:
				var a := TAU * i / n
				var p := Vector2(cos(a), sin(a))
				pts.append(c + p * rr)
				uvs.append((off + (Vector2(0.5, 0.5) + p * 0.5) * lato) / ts)
			draw_colored_polygon(pts, Color.WHITE, uvs, foto)
		else:
			draw_circle(c, r - 6.0, col)
			draw_circle(c - Vector2(0, r * 0.18), r * 0.62, Color(col.lightened(0.18), 0.6))
			var fs := 30 if sigla.length() <= 1 else 22
			var sz := font_b.get_string_size(sigla, HORIZONTAL_ALIGNMENT_LEFT, -1, fs)
			draw_string_outline(font_b, Vector2(c.x - sz.x * 0.5, c.y + fs * 0.36), sigla, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 6, Color(0.13, 0.07, 0.04))
			draw_string(font_b, Vector2(c.x - sz.x * 0.5, c.y + fs * 0.36), sigla, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color.WHITE)
