extends Node
# MODULO CONTROLLER (autoload "Pad", sempre attivo anche in pausa)
#
# Il gioco e' scritto per la tastiera: ogni livello legge tasti (I/O/P, SPAZIO, frecce...).
# Questo modulo traduce i tasti del joypad in tasti della tastiera "finti" (Input.parse_input_event),
# quindi TUTTI i livelli, i menu e le schermate funzionano col controller senza toccare la loro logica.
# La mappa dipende dal momento:
#   - menu, impostazioni, schermate di inizio/fine livello: A = INVIO, B = ESC, croce/stick = frecce
#   - durante la partita: X / Y / B = I / O / P (rispondi alla mamma), A = SPAZIO, START = pausa,
#     croce/stick = frecce, RB = SHIFT, LB = E, LT = T ... con qualche eccezione per livello (MAPPE).
# Per i movimenti analogici i livelli possono leggere Pad.asse_x() e Pad.stick().
# Le icone dei tasti (A verde, B rossa...) si disegnano con Pad.icona("A") e i livelli/HUD
# sanno se si sta usando il controller con Pad.in_uso (segnale device_changed).

signal device_changed(using_pad: bool)

const SOGLIA_ON := 0.5
const SOGLIA_OFF := 0.35
const ZONA_MORTA := 0.18
const RIP_RITARDO := 0.38       # nei menu, tenendo premuta una direzione si ripete
const RIP_PASSO := 0.11

# nomi dei tasti fisici (layout Xbox: A sotto, B destra, X sinistra, Y sopra)
const BOTTONI := {
	JOY_BUTTON_A: "A", JOY_BUTTON_B: "B", JOY_BUTTON_X: "X", JOY_BUTTON_Y: "Y",
	JOY_BUTTON_LEFT_SHOULDER: "LB", JOY_BUTTON_RIGHT_SHOULDER: "RB",
	JOY_BUTTON_START: "START", JOY_BUTTON_BACK: "BACK",
	JOY_BUTTON_DPAD_UP: "SU", JOY_BUTTON_DPAD_DOWN: "GIU", JOY_BUTTON_DPAD_LEFT: "SX", JOY_BUTTON_DPAD_RIGHT: "DX",
	JOY_BUTTON_LEFT_STICK: "L3", JOY_BUTTON_RIGHT_STICK: "R3",
}

const MAPPA_MENU := {
	"A": KEY_ENTER, "START": KEY_ENTER, "B": KEY_ESCAPE, "BACK": KEY_ESCAPE, "X": KEY_R,
	"SU": KEY_UP, "GIU": KEY_DOWN, "SX": KEY_LEFT, "DX": KEY_RIGHT, "LB": KEY_LEFT, "RB": KEY_RIGHT,
}
const MAPPA_GIOCO := {
	"X": KEY_I, "Y": KEY_O, "B": KEY_P, "A": KEY_SPACE,
	"START": KEY_ESCAPE, "BACK": KEY_ESCAPE,
	"SU": KEY_UP, "GIU": KEY_DOWN, "SX": KEY_LEFT, "DX": KEY_RIGHT,
	"RB": KEY_SHIFT, "RT": KEY_SHIFT, "LB": KEY_E, "LT": KEY_T,
}
# eccezioni per livello (nome del file della scena)
const MAPPE := {
	# colloquio: la croce sceglie la risposta per la selezionatrice (1 / 2 / 3)
	"colloquio3d": {"SX": KEY_1, "SU": KEY_2, "DX": KEY_3},
	# call: croce = risposte al capo, A = microfono
	"call3d": {"SX": KEY_1, "SU": KEY_2, "DX": KEY_3, "A": KEY_M},
	# funerale: i tasti da premere al volo sono W A S D
	"funerale3d": {"SU": KEY_W, "SX": KEY_A, "GIU": KEY_S, "DX": KEY_D},
	# patente: anche i grilletti frenano
	"patente3d": {"LT": KEY_SPACE, "RT": KEY_SPACE},
	# Lucifero: A rotola, RT/RB tira la ciabatta
	"lucifero3d": {"RT": KEY_F, "RB": KEY_SHIFT},
	# l'Archivista (boss del Purgatorio): stessi comandi di Lucifero
	"archivista3d": {"RT": KEY_F, "RB": KEY_SHIFT},
	"mamma_boss3d": {"RT": KEY_F, "RB": KEY_SHIFT, "X": KEY_E},
	# Purgatorio (parkour): RT si aggrappa, RB corre, LB lumino
	"purgatorio3d": {"RT": KEY_E, "RB": KEY_SHIFT, "LB": KEY_Q},
}

# Legenda dei comandi per la schermata di inizio di ogni livello: [[tasti...], testo]
const LEGENDE := {
	"cameriere3d": [[["SXDX"], "inclini il vassoio"], [["X", "Y", "B"], "rispondi alla mamma"]],
	"appuntamento3d": [[["A"], "(tieni) guardi il telefono"], [["X", "Y", "B"], "rispondi alla mamma"]],
	"fuga3d": [[["SXDX"], "cambi corsia"], [["A"], "salti"], [["X", "Y", "B"], "rispondi alla mamma"]],
	"colloquio3d": [[["A"], "(tieni) ti asciughi"], [["CROCE"], "rispondi a lei"], [["X", "Y", "B"], "la mamma"]],
	"mamma3d": [[["STICK"], "corri"], [["RB"], "scatto"], [["LB"], "nasconditi"], [["X", "Y", "B"], "rispondi"]],
	"funambolo3d": [[["SXDX"], "stai in equilibrio"], [["X", "Y", "B"], "rispondi alla mamma"]],
	"funerale3d": [[["CROCE"], "trattieni le risate"], [["X", "Y", "B"], "rispondi alla mamma"]],
	"call3d": [[["A"], "microfono"], [["CROCE"], "rispondi al capo"], [["X", "Y", "B"], "la mamma"]],
	"patente3d": [[["SXDX"], "sterzi"], [["A"], "freni"], [["X", "Y", "B"], "rispondi alla mamma"]],
	"eredita3d": [[["STICK"], "corri"], [["RB"], "spintone"], [["LB"], "molla"], [["X", "Y", "B"], "rispondi"]],
	"aldila3d": [[["SXDX"], "smisti le anime"], [["X", "Y", "B"], "rispondi alla mamma"]],
	"dentista3d": [[["CROCE"], "bocca (su/giu') e braccioli (sx/dx)"], [["X", "Y", "B"], "rispondi alla mamma"]],
	"inferno3d": [[["STICK"], "ti sposti mentre cadi"], [["X", "Y", "B"], "rispondi alla mamma"]],
	"purgatorio3d": [[["STICK"], "cammini (destra: guardi)"], [["A"], "salti"], [["RT"], "ti aggrappi / sali"], [["RB"], "corri"], [["LB"], "lumino"], [["X", "Y", "B"], "la mamma"]],
	"paradiso3d": [[["STICK"], "cammini (destra: guardi)"], [["A"], "salti / lancio dalla stella"], [["RB"], "corri"], [["X", "Y", "B"], "la mamma"]],
	"lucifero3d": [[["STICK"], "ti muovi (destra: guardi)"], [["A"], "rotoli"], [["RB"], "scatto"], [["RT"], "tiri la ciabatta"], [["X", "Y", "B"], "la mamma"]],
	"archivista3d": [[["STICK"], "ti muovi (destra: guardi)"], [["A"], "rotoli"], [["RB"], "scatto"], [["RT"], "tiri la ciabatta"], [["X", "Y", "B"], "la mamma"]],
	"mamma_boss3d": [[["STICK"], "ti muovi (destra: guardi)"], [["A"], "rotoli"], [["RB"], "scatto"], [["RT"], "tiri il telefono"], [["X"], "usi le cose (tieni premuto sul divano)"]],
}

const COLORI := {
	"A": Color(0.33, 0.73, 0.25), "B": Color(0.86, 0.22, 0.2), "X": Color(0.2, 0.47, 0.9), "Y": Color(0.95, 0.72, 0.1),
}

var in_uso := false              # true = l'ultimo input e' arrivato dal controller
var vibrazione := true
var _premuti := {}               # nome tasto -> keycode premuto (si rilascia lo stesso)
var _assi := {}                  # "SX"/"DX"/"SU"/"GIU"/"LT"/"RT" (da stick e grilletti) -> bool
var _croce := {}                 # direzioni tenute dalla croce
var _rip := {}                   # nome -> [keycode, tempo]
var _stick := Vector2.ZERO
var _stick_dx := Vector2.ZERO


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	# i comandi "ui_*" di Godot rispondono gia' al joypad: li togliamo, perche' arrivano
	# come tasti finti (altrimenti un tasto del controller varrebbe doppio nei menu)
	for a in InputMap.get_actions():
		if not String(a).begins_with("ui_"):
			continue
		for e in InputMap.action_get_events(a):
			if e is InputEventJoypadButton or e is InputEventJoypadMotion:
				InputMap.action_erase_event(a, e)
	Input.joy_connection_changed.connect(_on_joy)


func _on_joy(_device: int, connected: bool) -> void:
	if not connected and Input.get_connected_joypads().is_empty():
		_rilascia_tutto()
		_set_uso(false)


# ------------------------------------------------------------ API per i livelli

func connesso() -> bool:
	return not Input.get_connected_joypads().is_empty()


# stick sinistro (con zona morta), Vector2.ZERO se non lo si tocca
func stick() -> Vector2:
	return _stick


# stick destro (con zona morta): per guardare in prima persona
func stick_dx() -> Vector2:
	return _stick_dx


# inclinazione orizzontale analogica: 0 se lo stick e' fermo (allora valgono i tasti)
func asse_x() -> float:
	return _stick.x


# vibrazione (debole, forte: 0..1, durata in secondi)
func vibra(debole: float, forte: float, durata: float) -> void:
	if not vibrazione or not in_uso:
		return
	for d in Input.get_connected_joypads():
		Input.start_joy_vibration(d, clampf(debole, 0.0, 1.0), clampf(forte, 0.0, 1.0), durata)


# ------------------------------------------------------------ traduzione joypad -> tasti

func _set_uso(v: bool) -> void:
	if v == in_uso:
		return
	in_uso = v
	device_changed.emit(v)


func _input(event: InputEvent) -> void:
	if event is InputEventJoypadButton:
		get_viewport().set_input_as_handled()
		_set_uso(true)
		var nome: String = BOTTONI.get(event.button_index, "")
		if nome == "":
			return
		if nome in ["SU", "GIU", "SX", "DX"]:
			_croce[nome] = event.pressed
		_tasto(nome, event.pressed)
	elif event is InputEventJoypadMotion:
		get_viewport().set_input_as_handled()
		_asse(event)
	elif (event is InputEventKey and not event.has_meta("pad")) or event is InputEventMouseButton:
		if event.is_pressed():
			_set_uso(false)


func _asse(ev: InputEventJoypadMotion) -> void:
	var v: float = ev.axis_value
	match ev.axis:
		JOY_AXIS_LEFT_X:
			_stick.x = _zm(v)
			_soglia("SX", -v)
			_soglia("DX", v)
		JOY_AXIS_LEFT_Y:
			_stick.y = _zm(v)
			_soglia("SU", -v)
			_soglia("GIU", v)
		JOY_AXIS_RIGHT_X:
			_stick_dx.x = _zm(v)
		JOY_AXIS_RIGHT_Y:
			_stick_dx.y = _zm(v)
		JOY_AXIS_TRIGGER_LEFT:
			_soglia("LT", v)
		JOY_AXIS_TRIGGER_RIGHT:
			_soglia("RT", v)
	if _stick.length() > 0.5:
		_set_uso(true)


func _zm(v: float) -> float:
	if absf(v) < ZONA_MORTA:
		return 0.0
	return signf(v) * (absf(v) - ZONA_MORTA) / (1.0 - ZONA_MORTA)


func _soglia(nome: String, v: float) -> void:
	var on: bool = _assi.get(nome, false)
	if not on and v > SOGLIA_ON:
		_assi[nome] = true
		_set_uso(true)
		if not _croce.get(nome, false):
			_tasto(nome, true)
	elif on and v < SOGLIA_OFF:
		_assi[nome] = false
		if not _croce.get(nome, false):
			_tasto(nome, false)


func _contesto() -> String:
	if Impostazioni.is_open or Obiettivi.is_open:
		return "menu"
	var hud := get_tree().get_first_node_in_group("hud3d")
	if hud == null:
		return "menu"
	if hud.overlay != null and hud.overlay.visible:
		return "menu"
	return "gioco"


func _scena() -> String:
	var s := get_tree().current_scene
	if s == null or s.scene_file_path == "":
		return ""
	return s.scene_file_path.get_file().get_basename()


func _mappa(nome: String) -> int:
	if _contesto() == "menu":
		return MAPPA_MENU.get(nome, KEY_NONE)
	var extra: Dictionary = MAPPE.get(_scena(), {})
	if extra.has(nome):
		return extra[nome]
	return MAPPA_GIOCO.get(nome, KEY_NONE)


func _tasto(nome: String, giu: bool) -> void:
	if giu:
		if _premuti.has(nome):
			return
		var k := _mappa(nome)
		if k == KEY_NONE:
			return
		_premuti[nome] = k
		_manda(k, true)
		if k in [KEY_UP, KEY_DOWN, KEY_LEFT, KEY_RIGHT] and _contesto() == "menu":
			_rip[nome] = [k, RIP_RITARDO]
	else:
		_rip.erase(nome)
		if not _premuti.has(nome):
			return
		_manda(_premuti[nome], false)
		_premuti.erase(nome)


func _manda(k: int, giu: bool, eco: bool = false) -> void:
	var ev := InputEventKey.new()
	ev.set_meta("pad", true)       # cosi' si distingue dalla tastiera vera (il device resta 0: valgono le azioni ui_*)
	ev.keycode = k
	ev.physical_keycode = k
	ev.pressed = giu
	ev.echo = eco
	Input.parse_input_event(ev)


func _rilascia_tutto() -> void:
	for nome in _premuti.keys():
		_manda(_premuti[nome], false)
	_premuti.clear()
	_assi.clear()
	_croce.clear()
	_rip.clear()
	_stick = Vector2.ZERO
	_stick_dx = Vector2.ZERO


func _process(delta: float) -> void:
	for nome in _rip.keys():
		var r: Array = _rip[nome]
		r[1] -= delta
		if r[1] <= 0.0:
			r[1] = RIP_PASSO
			_manda(r[0], true, true)


func _notification(what: int) -> void:
	# cambio di finestra: niente tasti "incastrati"
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_rilascia_tutto()


# ------------------------------------------------------------ icone dei tasti

# Un tastino disegnato (cerchio colorato con la lettera, dorsali, croce, stick...).
func icona(nome: String, lato: float = 30.0) -> Control:
	var c := IconaPad.new()
	c.nome = nome
	c.custom_minimum_size = Vector2(lato * (1.5 if nome in ["LB", "RB", "LT", "RT", "START", "SXDX"] else 1.0), lato)
	return c


# Riga di legenda per la schermata d'inizio del livello corrente (null se non serve).
func legenda(scena: String, font: Font) -> Control:
	if not LEGENDE.has(scena):
		return null
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 22)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for voce in LEGENDE[scena]:
		var g := HBoxContainer.new()
		g.add_theme_constant_override("separation", 4)
		g.mouse_filter = Control.MOUSE_FILTER_IGNORE
		for n in voce[0]:
			g.add_child(icona(n, 26.0))
		var l := Label.new()
		l.text = " " + tr(voce[1])
		l.add_theme_font_override("font", font)
		l.add_theme_font_size_override("font_size", 15)
		l.add_theme_color_override("font_color", Color(1, 0.95, 0.88))
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		g.add_child(l)
		row.add_child(g)
	row.add_child(icona("START", 26.0))
	var p := Label.new()
	p.text = tr("pausa")
	p.add_theme_font_override("font", font)
	p.add_theme_font_size_override("font_size", 15)
	p.add_theme_color_override("font_color", Color(1, 0.95, 0.88))
	row.get_child(row.get_child_count() - 1).add_sibling(p)
	return row


class IconaPad extends Control:
	var nome := "A"

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var s := size
		var c := s * 0.5
		var r := minf(s.x, s.y) * 0.5
		var font := ThemeDB.fallback_font
		var fb = load("res://assets/font/Poppins-Bold.ttf")
		if fb is Font:
			font = fb
		var scuro := Color(0.08, 0.08, 0.1, 0.92)
		var chiaro := Color(1, 1, 1, 0.95)
		match nome:
			"A", "B", "X", "Y":
				var col: Color = COLORI[nome]
				draw_circle(c + Vector2(0, 1.5), r, Color(0, 0, 0, 0.45))
				draw_circle(c, r, scuro)
				draw_circle(c, r - 2.0, col.darkened(0.15))
				draw_circle(c - Vector2(0, r * 0.12), r - 4.0, col)
				_testo(font, nome, c, r * 1.15, chiaro)
			"LB", "RB", "LT", "RT", "START", "BACK":
				var rr := Rect2(Vector2(1, s.y * 0.14), Vector2(s.x - 2, s.y * 0.72))
				var sb := StyleBoxFlat.new()
				sb.bg_color = scuro
				sb.border_color = Color(1, 1, 1, 0.55)
				sb.set_border_width_all(2)
				sb.set_corner_radius_all(int(s.y * 0.36) if nome != "LT" and nome != "RT" else 5)
				if nome == "LT" or nome == "RT":
					sb.corner_radius_top_left = int(s.y * 0.36)
					sb.corner_radius_top_right = int(s.y * 0.36)
				sb.anti_aliasing = true
				draw_style_box(sb, rr)
				if nome == "START":
					for i in 3:
						var y := c.y - 5.0 + float(i) * 5.0
						draw_line(Vector2(c.x - 7, y), Vector2(c.x + 7, y), chiaro, 2.0, true)
				else:
					_testo(font, nome, c, s.y * 0.42, chiaro)
			"STICK":
				draw_circle(c, r, scuro)
				draw_arc(c, r - 1.5, 0, TAU, 32, Color(1, 1, 1, 0.55), 2.0, true)
				draw_circle(c, r * 0.55, Color(0.35, 0.36, 0.4))
				_testo(font, "L", c, r * 0.9, chiaro)
			_:
				# croce direzionale (CROCE), solo sinistra/destra evidenziate (SXDX) o una direzione
				var w := minf(s.x, s.y) * 0.34
				var L := minf(s.x, s.y) * 0.5
				var cc := c
				var base := Color(0.3, 0.31, 0.35)
				draw_rect(Rect2(cc - Vector2(L, w * 0.5), Vector2(L * 2, w)), scuro)
				draw_rect(Rect2(cc - Vector2(w * 0.5, L), Vector2(w, L * 2)), scuro)
				draw_rect(Rect2(cc - Vector2(L - 2, w * 0.5 - 2), Vector2(L * 2 - 4, w - 4)), base)
				draw_rect(Rect2(cc - Vector2(w * 0.5 - 2, L - 2), Vector2(w - 4, L * 2 - 4)), base)
				var hl := Color(1, 0.75, 0.3)
				var dirs := {"SU": Vector2(0, -1), "GIU": Vector2(0, 1), "SX": Vector2(-1, 0), "DX": Vector2(1, 0)}
				var on: Array = []
				if nome == "SXDX":
					on = ["SX", "DX"]
				elif nome == "CROCE":
					on = ["SX", "SU", "DX"]
				elif dirs.has(nome):
					on = [nome]
				for d in on:
					var v: Vector2 = dirs[d]
					var p := cc + v * L * 0.62
					var a := v * w * 0.32
					var b := Vector2(-v.y, v.x) * w * 0.3
					draw_colored_polygon(PackedVector2Array([p + a, p - a * 0.6 + b, p - a * 0.6 - b]), hl)

	func _testo(font: Font, t: String, c: Vector2, fs: float, col: Color) -> void:
		var f := int(fs)
		var w := font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, f).x
		var asc := font.get_ascent(f)
		var desc := font.get_descent(f)
		draw_string(font, Vector2(c.x - w * 0.5, c.y + (asc - desc) * 0.5 - 1.0), t, HORIZONTAL_ALIGNMENT_LEFT, -1, f, col)
