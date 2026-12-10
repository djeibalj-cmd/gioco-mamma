extends RefCounted
# Schermata di inizio livello: i comandi disegnati come tasti veri.
# Ogni voce: [azione, [tasti], [tasti alternativi] (facoltativo)].
# Tasti speciali: "SPAZIO", "SHIFT", "MOUSE" (muovi il mouse), "CLIC" (tasto sinistro),
# "SX"/"DX"/"SU"/"GIU" (frecce disegnate).

const IOP := ["I", "O", "P"]
const N123 := ["1", "2", "3"]
const WASD := ["W", "A", "S", "D"]
const FRECCE := ["SX", "SU", "GIU", "DX"]

const TASTI := {
	"cameriere3d": [["inclini il vassoio", ["A", "D"], ["SX", "DX"]], ["rispondi alla mamma", IOP]],
	"appuntamento3d": [["tieni premuto: guardi il telefono", ["SPAZIO"]], ["rispondi alla mamma", IOP]],
	"fuga3d": [["cambi corsia", ["A", "D"], ["SX", "DX"]], ["salti cassette e transenne", ["SPAZIO"]], ["rispondi alla mamma", IOP, N123]],
	"colloquio3d": [["tieni premuto: ti asciughi la fronte", ["SPAZIO"]], ["rispondi alla selezionatrice", N123], ["rispondi alla mamma", IOP]],
	"mamma3d": [["corri", WASD], ["scatto", ["SHIFT"]], ["nasconditi", ["E"]], ["finale segreto", ["T"]], ["rispondi alla mamma", IOP, N123]],
	"funambolo3d": [["sposti il peso", ["A", "D"], ["SX", "DX"]], ["rispondi alla mamma", IOP]],
	"funerale3d": [["premi il tasto che compare, per trattenerti", WASD], ["rispondi alla mamma (sottovoce)", IOP, N123]],
	"call3d": [["accendi / spegni il microfono", ["M"]], ["rispondi al capo (microfono ACCESO)", N123], ["rispondi alla mamma (microfono SPENTO)", IOP]],
	"patente3d": [["sterzi", ["A", "D"], ["SX", "DX"]], ["freni (l'auto accelera da sola)", ["S"], ["SPAZIO"]], ["rispondi alla mamma", IOP]],
	"eredita3d": [["corri", WASD, FRECCE], ["spintone: le fa mollare quello che porta", ["SHIFT"]], ["molli l'oggetto", ["E"]], ["rispondi alla mamma", IOP, N123]],
	"aldila3d": [["mandi l'anima in PARADISO", ["A"]], ["mandi l'anima all'INFERNO", ["D"]], ["rispondi alla mamma", IOP]],
	"dentista3d": [["apri / chiudi la bocca", ["W", "S"]], ["stringi il bracciolo (quando tocca il nervo)", ["A", "D"]], ["rispondi alla mamma", IOP, N123]],
	"inferno3d": [["ti sposti mentre cadi", WASD], ["rispondi alla mamma", IOP, N123]],
	"purgatorio3d": [["cammini", WASD], ["corri", ["SHIFT"]], ["salti", ["SPAZIO"]], ["ti aggrappi al bordo, poi SPAZIO per salire", ["E"]], ["lumino: ti indica la risposta giusta", ["Q"]], ["rispondi alla mamma", IOP, N123]],
	"paradiso3d": [["cammini", WASD], ["guardi", ["MOUSE"]], ["corri", ["SHIFT"]], ["salti / parti dalla stella", ["SPAZIO"]], ["rispondi alla mamma", IOP, N123]],
	"lucifero3d": [["ti muovi", WASD], ["guardi e miri", ["MOUSE"]], ["rotoli: niente ti colpisce", ["SPAZIO"]], ["scatto (consuma il fiato)", ["SHIFT"]], ["tiri una ciabatta", ["CLIC"], ["F"]], ["rispondi alla mamma", IOP, N123]],
	"archivista3d": [["ti muovi", WASD], ["guardi e miri", ["MOUSE"]], ["rotoli: niente ti colpisce", ["SPAZIO"]], ["scatto (consuma il fiato)", ["SHIFT"]], ["tiri la ciabatta", ["CLIC"], ["F"]], ["rispondi alla mamma", IOP, N123]],
	"mamma_boss3d": [["ti muovi", WASD], ["guardi e miri", ["MOUSE"]], ["rotoli", ["SPAZIO"]], ["scatto", ["SHIFT"]], ["tiri il TELEFONO (poi corri a riprenderlo)", ["CLIC"], ["F"]]],
}

# righe del testo di intro che sono comandi (si tolgono: li disegniamo noi)
static var _re: RegEx


static func ha(scena: String) -> bool:
	return TASTI.has(scena)


# il testo dell'intro (gia' tradotto) senza le righe dei comandi
static func solo_storia(testo: String) -> String:
	if _re == null:
		_re = RegEx.new()
		_re.compile("^(W A S D|WASD|SHIFT|SPAZIO|SPACE|MOUSE|CLIC|CLICK|INVIO|ENTER|[WASDIOPEQMTF123])( |/|$)")
	var out: Array = []
	for riga in testo.split("\n"):
		var r: String = riga.strip_edges()
		if r.contains("  ") and _re.search(r) != null:
			continue
		if r == "" and (out.is_empty() or out[-1] == ""):
			continue
		out.append(r)
	while not out.is_empty() and out[-1] == "":
		out.pop_back()
	return "\n".join(out)


# griglia di schede: azione sopra, tasti sotto
static func griglia(scena: String, larghezza: float, font_b: Font, font_m: Font, accento: Color) -> Control:
	var voci: Array = TASTI[scena]
	var col := 3 if voci.size() > 4 or voci.size() == 3 else 2
	if voci.size() == 1:
		col = 1
	var sep := 12.0
	var cw := floorf((larghezza - sep * (col - 1)) / col)
	# se un'azione va su due righe, tutte le schede si allungano (il testo non tocca i tasti)
	var ch := 88.0
	for v in voci:
		if font_b.get_string_size(tr_(v[0]).to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x > cw - 20:
			ch = 106.0
	var righe := int(ceil(voci.size() / float(col)))
	var root := Control.new()
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.custom_minimum_size = Vector2(larghezza, righe * ch + (righe - 1) * sep)
	root.size = root.custom_minimum_size
	for i in voci.size():
		var v: Array = voci[i]
		var riga := i / col
		var nella := voci.size() - riga * col if riga == righe - 1 else col
		nella = mini(nella, col)
		var x0 := (larghezza - (nella * cw + (nella - 1) * sep)) * 0.5
		var scheda := Scheda.new()
		scheda.position = Vector2(x0 + (i % col) * (cw + sep), riga * (ch + sep))
		scheda.size = Vector2(cw, ch)
		scheda.azione = tr_(v[0])
		scheda.tasti = v[1]
		scheda.alt = v[2] if v.size() > 2 else []
		scheda.font_b = font_b
		scheda.font_m = font_m
		scheda.accento = accento
		root.add_child(scheda)
	return root


static func tr_(s: String) -> String:
	return TranslationServer.translate(s)


class Scheda extends Control:
	var azione := ""
	var tasti: Array = []
	var alt: Array = []
	var font_b: Font
	var font_m: Font
	var accento := Color(1, 0.6, 0.26)
	const ALTO := 38.0

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _larg(k: String) -> float:
		match k:
			"SPAZIO":
				return 104.0
			"SHIFT":
				return 74.0
			"CLIC":
				return 30.0
			"MOUSE":
				return 50.0
		return ALTO

	func _draw() -> void:
		var r := Rect2(Vector2.ZERO, size)
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.03, 0.025, 0.03, 0.62)
		sb.border_color = Color(accento.lightened(0.35), 0.35)
		sb.set_border_width_all(1)
		sb.set_corner_radius_all(14)
		draw_style_box(sb, r)
		# azione sopra (al massimo 2 righe, centrata)
		var fs := 15
		var righe := _a_capo(azione.to_upper(), size.x - 20, fs)
		var spazio := size.y - 12.0 - ALTO - 8.0
		var y := 8.0 + (spazio - 8.0 - righe.size() * (fs + 3)) * 0.5
		for rg in righe:
			var w := font_b.get_string_size(rg, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
			draw_string(font_b, Vector2((size.x - w) * 0.5, y + fs), rg, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, accento.lightened(0.55))
			y += fs + 3
		# tasti sotto
		var gap := 6.0
		var o_w := font_m.get_string_size(TranslationServer.translate("o"), HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x + 18.0
		var tot := 0.0
		for k in tasti:
			tot += _larg(k) + gap
		tot -= gap
		if not alt.is_empty():
			tot += o_w
			for k in alt:
				tot += _larg(k) + gap
			tot -= gap
		var scala := minf(1.0, (size.x - 16.0) / tot)
		draw_set_transform(Vector2(size.x * 0.5 - tot * scala * 0.5, size.y - 12.0 - ALTO * scala), 0.0, Vector2(scala, scala))
		var x := 0.0
		for k in tasti:
			_tasto(k, x)
			x += _larg(k) + gap
		if not alt.is_empty():
			x -= gap
			var ot := TranslationServer.translate("o")
			draw_string(font_b, Vector2(x + 9.0, ALTO * 0.5 + 4.0), ot, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(1, 0.92, 0.82, 0.9))
			x += o_w
			for k in alt:
				_tasto(k, x)
				x += _larg(k) + gap
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	func _a_capo(t: String, w: float, fs: int) -> Array:
		var out: Array = []
		var cur := ""
		for p in t.split(" "):
			var prova := p if cur == "" else cur + " " + p
			if cur != "" and font_b.get_string_size(prova, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > w:
				out.append(cur)
				cur = p
			else:
				cur = prova
		if cur != "":
			out.append(cur)
		return out

	func _tasto(k: String, x: float) -> void:
		var w := _larg(k)
		if k == "MOUSE" or k == "CLIC":
			_mouse(Vector2(x + (10.0 if k == "MOUSE" else 0.0), 0), k == "CLIC")
			return
		# tastino della tastiera: corpo chiaro con il "gradino" sotto
		var base := Rect2(x, 0, w, ALTO)
		var sb := StyleBoxFlat.new()
		sb.set_corner_radius_all(7)
		sb.bg_color = Color(0.62, 0.58, 0.55)
		draw_style_box(sb, base)
		var top := Rect2(x, 0, w, ALTO - 5)
		sb.bg_color = Color(0.97, 0.95, 0.92)
		sb.border_color = Color(1, 1, 1)
		draw_style_box(sb, top)
		var c := top.get_center()
		var ink := Color(0.16, 0.1, 0.07)
		match k:
			"SX", "DX", "SU", "GIU":
				var d := {"SX": Vector2.LEFT, "DX": Vector2.RIGHT, "SU": Vector2.UP, "GIU": Vector2.DOWN}[k] as Vector2
				var n := Vector2(-d.y, d.x)
				draw_colored_polygon(PackedVector2Array([c + d * 9.0, c - d * 6.0 + n * 8.0, c - d * 6.0 - n * 8.0]), ink)
			_:
				var lab: String = TranslationServer.translate(k) if k == "SPAZIO" else k
				var fs := 17 if lab.length() <= 1 else 13
				var sz := font_b.get_string_size(lab, HORIZONTAL_ALIGNMENT_LEFT, -1, fs)
				draw_string(font_b, Vector2(c.x - sz.x * 0.5, c.y + fs * 0.36), lab, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, ink)

	func _mouse(p: Vector2, clic: bool) -> void:
		var w := 30.0
		var h := ALTO
		var corpo := Rect2(p, Vector2(w, h))
		var sb := StyleBoxFlat.new()
		sb.set_corner_radius_all(14)
		sb.corner_radius_bottom_left = 15
		sb.corner_radius_bottom_right = 15
		sb.bg_color = Color(0.97, 0.95, 0.92)
		draw_style_box(sb, corpo)
		var ink := Color(0.16, 0.1, 0.07)
		if clic:
			# tasto sinistro acceso
			var sb2 := StyleBoxFlat.new()
			sb2.bg_color = accento
			sb2.corner_radius_top_left = 14
			draw_style_box(sb2, Rect2(p, Vector2(w * 0.5, h * 0.42)))
		draw_line(p + Vector2(w * 0.5, 0), p + Vector2(w * 0.5, h * 0.42), ink, 1.5)
		draw_line(p + Vector2(1, h * 0.42), p + Vector2(w - 1, h * 0.42), ink, 1.5)
		if not clic:
			# rotella e frecce di movimento ai lati
			draw_rect(Rect2(p + Vector2(w * 0.5 - 2, h * 0.12), Vector2(4, 8)), ink)
			for s in [-1.0, 1.0]:
				var c := p + Vector2(w * 0.5 + s * (w * 0.5 + 6.0), h * 0.6)
				draw_colored_polygon(PackedVector2Array([c + Vector2(s * 5, 0), c + Vector2(-s * 2, -5), c + Vector2(-s * 2, 5)]), Color(1, 0.92, 0.82, 0.85))
