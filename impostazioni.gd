extends CanvasLayer
# MODULO IMPOSTAZIONI (autoload "Impostazioni", sempre attivo anche in pausa)
# Versione Godot del modulo impostazioni.html: volume e luminosita', salvati su disco.
#
# COME SI USA NEL GIOCO:
# - Apri la schermata:          Impostazioni.open()
# - Chiudi:                     Impostazioni.close()   (lo fanno gia' "Indietro" ed ESC)
# - Volume corrente (0..1):     Impostazioni.volume    (applicato a tutto l'audio del gioco)
# - Luminosita' (0.4..1.5):     Impostazioni.brightness (applicata a tutto lo schermo)
# - Reagire ai cambi:           Impostazioni.changed.connect(func(vol, lum): ...)
# - Fare qualcosa alla chiusura: Impostazioni.on_close = func(): ...   (oppure il segnale closed)
# La pausa (pausa.gd) apre questa stessa schermata in "modalita' pausa":
# titolo "Pausa", pulsante "Riprendi" e in piu' "Esci al menu".

signal changed(volume: float, brightness: float)
signal closed
signal quit_requested
signal language_changed(lang: String)

const SAVE_PATH := "user://impostazioni.cfg"
const DEF_VOLUME := 70
const DEF_BRIGHTNESS := 100
const DEF_LANG := "it"
const LINGUE := [["it", "Italiano"], ["en", "English"]]
const BRI_MIN := 40
const BRI_MAX := 150

# colori (come le variabili CSS del modulo originale)
const C_BG := Color("14161f")
const C_PANEL := Color("1f2330")
const C_TEXT := Color("f2f3f7")
const C_MUTED := Color("9aa1b5")
const C_ACCENT := Color("ffb703")
const C_TRACK := Color("3a4054")

var vol_pct := DEF_VOLUME
var bri_pct := DEF_BRIGHTNESS
var lang := DEF_LANG
var on_close: Callable = Callable()
var is_open := false
var pause_mode := false

var volume: float:
	get:
		return vol_pct / 100.0
var brightness: float:
	get:
		return bri_pct / 100.0

var root: Control
var title: Label
var vol_slider: HSlider
var bri_slider: HSlider
var vol_val: Label
var bri_val: Label
var back_btn: Button
var reset_btn: Button
var quit_btn: Button
var lang_btns := {}
var bright_layer: CanvasLayer
var bright_rect: ColorRect
var bright_mat: ShaderMaterial
var beep_player: AudioStreamPlayer
var dragging := false
var refreshing := false
var font_bold: Font
var font_med: Font


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 100
	font_bold = _font("Poppins-Bold.ttf")
	font_med = _font("Poppins-Medium.ttf")
	_load()
	TranslationServer.add_translation(preload("res://lingua.gd").new())
	_apply_lang()
	_build_brightness()
	_build_ui()
	_build_beep()
	_refresh_ui()
	_apply()


# ------------------------------------------------------------ API

func open(as_pause: bool = false) -> void:
	pause_mode = as_pause
	title.text = "Pausa" if as_pause else "Impostazioni"
	back_btn.text = "Riprendi" if as_pause else "Indietro"
	quit_btn.visible = as_pause
	_refresh_ui()
	root.visible = true
	is_open = true
	back_btn.grab_focus()


func close() -> void:
	if not is_open:
		return
	_hide()
	closed.emit()
	if on_close.is_valid():
		on_close.call()


# Chiude senza avvisare nessuno (usato dalla pausa quando si esce dal livello).
func hide_silent() -> void:
	_hide()


func _hide() -> void:
	root.visible = false
	is_open = false
	pause_mode = false
	dragging = false
	var f := root.get_viewport().gui_get_focus_owner()
	if f != null and root.is_ancestor_of(f):
		f.release_focus()


# ------------------------------------------------------------ salvataggio e applicazione

func _load() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) == OK:
		vol_pct = clampi(int(cfg.get_value("impostazioni", "volume", DEF_VOLUME)), 0, 100)
		bri_pct = clampi(int(cfg.get_value("impostazioni", "luminosita", DEF_BRIGHTNESS)), BRI_MIN, BRI_MAX)
		lang = str(cfg.get_value("impostazioni", "lingua", DEF_LANG))
	# per le prove: LINGUA=en forza la lingua senza toccare il salvataggio
	var forced := OS.get_environment("LINGUA")
	if forced != "":
		lang = forced
	if lang != "it" and lang != "en":
		lang = DEF_LANG


func _save() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("impostazioni", "volume", vol_pct)
	cfg.set_value("impostazioni", "luminosita", bri_pct)
	cfg.set_value("impostazioni", "lingua", lang)
	cfg.save(SAVE_PATH)


func _apply() -> void:
	# volume: bus principale (Master), vale per musica, voci ed effetti
	var bus := AudioServer.get_bus_index("Master")
	AudioServer.set_bus_mute(bus, vol_pct <= 0)
	if vol_pct > 0:
		AudioServer.set_bus_volume_db(bus, linear_to_db(volume))
	# luminosita': sotto 100% scurisce, sopra schiarisce (tutto lo schermo, menu compresi)
	bright_layer.visible = bri_pct != 100
	bright_mat.set_shader_parameter("amount", brightness)
	changed.emit(volume, brightness)


# Lingua del gioco: "it" o "en". I testi a schermo si aggiornano da soli.
func set_lang(l: String) -> void:
	if l == lang or (l != "it" and l != "en"):
		return
	lang = l
	_apply_lang()
	_save()
	_refresh_ui()
	language_changed.emit(lang)


func _apply_lang() -> void:
	TranslationServer.set_locale(lang)


func _refresh_ui() -> void:
	refreshing = true
	vol_slider.value = vol_pct
	bri_slider.value = bri_pct
	refreshing = false
	vol_val.text = "%d%%" % vol_pct
	bri_val.text = "%d%%" % bri_pct
	for k in lang_btns:
		var b: Button = lang_btns[k]
		b.set_pressed_no_signal(k == lang)


func _on_volume(v: float) -> void:
	if refreshing:
		return
	vol_pct = int(v)
	vol_val.text = "%d%%" % vol_pct
	_apply()
	_save()
	if not dragging:
		_beep()   # da tastiera o click sulla barra: si sente subito il volume


func _on_brightness(v: float) -> void:
	if refreshing:
		return
	bri_pct = int(v)
	bri_val.text = "%d%%" % bri_pct
	_apply()
	_save()


func _reset() -> void:
	vol_pct = DEF_VOLUME
	bri_pct = DEF_BRIGHTNESS
	_refresh_ui()
	_apply()
	_save()


func _input(event: InputEvent) -> void:
	if not is_open:
		return
	var ev := event as InputEventKey
	if ev != null and ev.pressed and not ev.echo and ev.keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		close()


# ------------------------------------------------------------ suono di prova

func _build_beep() -> void:
	# breve "bip" a 660 Hz generato col codice, come nel modulo originale
	var rate := 44100
	var n := int(rate * 0.15)
	var data := PackedByteArray()
	data.resize(n * 2)
	for i in n:
		var env := minf(1.0, minf(float(i) / 220.0, float(n - i) / 660.0))
		var s := sin(TAU * 660.0 * float(i) / float(rate)) * 0.3 * env
		data.encode_s16(i * 2, int(s * 32767.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = rate
	w.stereo = false
	w.data = data
	beep_player = AudioStreamPlayer.new()
	beep_player.stream = w
	add_child(beep_player)


func _beep() -> void:
	if vol_pct > 0:
		beep_player.play()


# ------------------------------------------------------------ interfaccia

func _font(file: String) -> Font:
	var path := "res://assets/font/" + file
	if ResourceLoader.exists(path):
		var f = load(path)
		if f is Font:
			return f
	var ff := FontFile.new()
	if ff.load_dynamic_font(path) == OK:
		return ff
	return ThemeDB.fallback_font


func _box(bg: Color, radius: int, border: Color = Color(0, 0, 0, 0), bw: int = 0) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.set_corner_radius_all(radius)
	if bw > 0:
		s.border_color = border
		s.set_border_width_all(bw)
	s.anti_aliasing = true
	return s


func _build_brightness() -> void:
	# livello sopra a tutto che moltiplica i colori dello schermo
	bright_layer = CanvasLayer.new()
	bright_layer.layer = 127
	bright_layer.visible = false
	add_child(bright_layer)
	# copia lo schermo appena prima del filtro: cosi' include anche l'HUD (che a sua volta legge lo schermo)
	var bb := BackBufferCopy.new()
	bb.copy_mode = BackBufferCopy.COPY_MODE_VIEWPORT
	bright_layer.add_child(bb)
	bright_rect = ColorRect.new()
	bright_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	bright_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sh := Shader.new()
	sh.code = """
shader_type canvas_item;
uniform sampler2D screen_tex : hint_screen_texture, filter_nearest;
uniform float amount = 1.0;
void fragment() {
	COLOR = vec4(texture(screen_tex, SCREEN_UV).rgb * amount, 1.0);
}
"""
	bright_mat = ShaderMaterial.new()
	bright_mat.shader = sh
	bright_rect.material = bright_mat
	bright_layer.add_child(bright_rect)


func _grabber_texture() -> ImageTexture:
	# pallino bianco con bordo colorato (come lo slider del modulo)
	var sz := 30
	var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	var c := (sz - 1) * 0.5
	for y in sz:
		for x in sz:
			var d := Vector2(x - c, y - c).length()
			var a := clampf(c + 0.5 - d, 0.0, 1.0)
			var inner := clampf(c - 4.0 + 0.5 - d, 0.0, 1.0)
			var col := C_ACCENT.lerp(Color.WHITE, inner)
			col.a = a
			img.set_pixel(x, y, col)
	return ImageTexture.create_from_image(img)


func _slider(min_v: int, max_v: int) -> HSlider:
	var s := HSlider.new()
	s.min_value = min_v
	s.max_value = max_v
	s.step = 1
	s.custom_minimum_size = Vector2(0, 32)
	s.focus_mode = Control.FOCUS_ALL
	var track := _box(C_TRACK, 5)
	track.content_margin_top = 5
	track.content_margin_bottom = 5
	var fill := _box(C_ACCENT, 5)
	fill.content_margin_top = 5
	fill.content_margin_bottom = 5
	s.add_theme_stylebox_override("slider", track)
	s.add_theme_stylebox_override("grabber_area", fill)
	s.add_theme_stylebox_override("grabber_area_highlight", fill)
	var focus := _box(Color(0, 0, 0, 0), 10, C_ACCENT, 3)
	focus.draw_center = false
	focus.set_expand_margin_all(6)
	s.add_theme_stylebox_override("focus", focus)
	var g := _grabber_texture()
	s.add_theme_icon_override("grabber", g)
	s.add_theme_icon_override("grabber_highlight", g)
	s.drag_started.connect(_on_drag_start)
	s.drag_ended.connect(_on_drag_end.bind(s))
	return s


func _on_drag_start() -> void:
	dragging = true


func _on_drag_end(_changed: bool, s: HSlider) -> void:
	dragging = false
	if s == vol_slider:
		_beep()   # lasciato lo slider del volume: si sente il livello scelto


func _row(parent: Node, txt: String, slider: HSlider) -> Label:
	var row := VBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	parent.add_child(row)
	var head := HBoxContainer.new()
	row.add_child(head)
	var l := Label.new()
	l.text = txt
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.add_theme_font_override("font", font_bold)
	l.add_theme_font_size_override("font_size", 17)
	l.add_theme_color_override("font_color", C_TEXT)
	head.add_child(l)
	var v := Label.new()
	v.add_theme_font_override("font", font_bold)
	v.add_theme_font_size_override("font_size", 17)
	v.add_theme_color_override("font_color", C_ACCENT)
	head.add_child(v)
	row.add_child(slider)
	return v


func _button(parent: Node, txt: String, primary: bool) -> Button:
	var b := Button.new()
	b.text = txt
	b.focus_mode = Control.FOCUS_ALL
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var focus := _box(Color(0, 0, 0, 0), 12, C_TEXT if primary else C_ACCENT, 2)
	focus.draw_center = false
	focus.set_expand_margin_all(3)
	b.add_theme_stylebox_override("focus", focus)
	if primary:
		b.custom_minimum_size = Vector2(0, 52)
		b.add_theme_font_override("font", font_bold)
		b.add_theme_font_size_override("font_size", 18)
		b.add_theme_stylebox_override("normal", _box(C_ACCENT, 12))
		b.add_theme_stylebox_override("hover", _box(C_ACCENT.lightened(0.15), 12))
		b.add_theme_stylebox_override("pressed", _box(C_ACCENT.darkened(0.15), 12))
		for k in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
			b.add_theme_color_override(k, Color("1a1a1a"))
	else:
		b.custom_minimum_size = Vector2(0, 44)
		b.add_theme_font_override("font", font_med)
		b.add_theme_font_size_override("font_size", 15)
		var empty := StyleBoxEmpty.new()
		b.add_theme_stylebox_override("normal", empty)
		b.add_theme_stylebox_override("hover", _box(Color(1, 1, 1, 0.05), 12))
		b.add_theme_stylebox_override("pressed", _box(Color(1, 1, 1, 0.08), 12))
		b.add_theme_color_override("font_color", C_MUTED)
		b.add_theme_color_override("font_focus_color", C_MUTED)
		b.add_theme_color_override("font_hover_color", C_TEXT)
		b.add_theme_color_override("font_pressed_color", C_TEXT)
		b.add_theme_color_override("font_hover_pressed_color", C_TEXT)
	parent.add_child(b)
	return b


func _build_lang_row(parent: Node) -> void:
	var row := VBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	parent.add_child(row)
	var l := Label.new()
	l.text = "Lingua"
	l.add_theme_font_override("font", font_bold)
	l.add_theme_font_size_override("font_size", 17)
	l.add_theme_color_override("font_color", C_TEXT)
	row.add_child(l)
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 10)
	row.add_child(hb)
	var group := ButtonGroup.new()
	for pair in LINGUE:
		var code: String = pair[0]
		var b := Button.new()
		b.text = pair[1]
		b.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED   # i nomi delle lingue restano nella loro lingua
		b.toggle_mode = true
		b.button_group = group
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size = Vector2(0, 44)
		b.focus_mode = Control.FOCUS_ALL
		b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		b.add_theme_font_override("font", font_bold)
		b.add_theme_font_size_override("font_size", 16)
		b.add_theme_stylebox_override("normal", _box(C_TRACK, 12))
		b.add_theme_stylebox_override("hover", _box(C_TRACK.lightened(0.12), 12))
		b.add_theme_stylebox_override("pressed", _box(C_ACCENT, 12))
		b.add_theme_stylebox_override("hover_pressed", _box(C_ACCENT.lightened(0.15), 12))
		var focus := _box(Color(0, 0, 0, 0), 12, C_ACCENT, 2)
		focus.draw_center = false
		focus.set_expand_margin_all(3)
		b.add_theme_stylebox_override("focus", focus)
		b.add_theme_color_override("font_color", C_TEXT)
		b.add_theme_color_override("font_hover_color", C_TEXT)
		b.add_theme_color_override("font_focus_color", C_TEXT)
		b.add_theme_color_override("font_pressed_color", Color("1a1a1a"))
		b.add_theme_color_override("font_hover_pressed_color", Color("1a1a1a"))
		b.pressed.connect(set_lang.bind(code))
		hb.add_child(b)
		lang_btns[code] = b


func _build_ui() -> void:
	root = Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_STOP   # blocca i click verso il gioco sotto
	root.visible = false
	add_child(root)
	var bg := ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.color = C_BG
	root.add_child(bg)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(center)
	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(420, 0)
	var cs := _box(C_PANEL, 18)
	cs.content_margin_left = 24
	cs.content_margin_right = 24
	cs.content_margin_top = 28
	cs.content_margin_bottom = 28
	cs.shadow_color = Color(0, 0, 0, 0.45)
	cs.shadow_size = 20
	cs.shadow_offset = Vector2(0, 10)
	card.add_theme_stylebox_override("panel", cs)
	center.add_child(card)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 26)
	card.add_child(col)

	title = Label.new()
	title.text = "Impostazioni"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_override("font", font_bold)
	title.add_theme_font_size_override("font_size", 26)
	title.add_theme_color_override("font_color", C_TEXT)
	col.add_child(title)

	vol_slider = _slider(0, 100)
	vol_val = _row(col, "Volume", vol_slider)
	vol_slider.value_changed.connect(_on_volume)
	bri_slider = _slider(BRI_MIN, BRI_MAX)
	bri_val = _row(col, "Luminosità", bri_slider)
	bri_slider.value_changed.connect(_on_brightness)
	_build_lang_row(col)

	var btns := VBoxContainer.new()
	btns.add_theme_constant_override("separation", 10)
	col.add_child(btns)
	back_btn = _button(btns, "Indietro", true)
	back_btn.pressed.connect(close)
	reset_btn = _button(btns, "Ripristina predefiniti", false)
	reset_btn.pressed.connect(_reset)
	quit_btn = _button(btns, "Esci al menu", false)
	quit_btn.pressed.connect(func(): quit_requested.emit())
	quit_btn.visible = false
