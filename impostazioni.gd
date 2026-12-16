extends CanvasLayer
# MODULO IMPOSTAZIONI (autoload "Impostazioni", sempre attivo anche in pausa)
# Audio (generale, musica, effetti, voci), luminosita', lingua, grafica e controller; salvati su disco.
#
# COME SI USA NEL GIOCO:
# - Apri la schermata:          Impostazioni.open()
# - Chiudi:                     Impostazioni.close()   (lo fanno gia' "Indietro", ESC e B del controller)
# - Volume generale (0..1):     Impostazioni.volume
# - Luminosita' (0.4..1.5):     Impostazioni.brightness (applicata a tutto lo schermo)
# - Qualita' per i livelli:     Impostazioni.qualita_livelli()  -> 0 bassa, 1 media, 2 alta
# - Reagire ai cambi:           Impostazioni.changed.connect(func(vol, lum): ...)
# - Fare qualcosa alla chiusura: Impostazioni.on_close = func(): ...   (oppure il segnale closed)
# La pausa (pausa.gd) apre questa stessa schermata in "modalita' pausa":
# titolo "Pausa", pulsante "Riprendi" e in piu' "Esci al menu".
#
# GRAFICA: modalita' schermo, risoluzione (in finestra = grandezza della finestra; a schermo intero
# = risoluzione del 3D, scalata con FSR), V-Sync, limite FPS, qualita' (Bassa / Media / Alta / Ultra).
# La qualita' agisce su antialiasing, ombre, SSAO, nebbia volumetrica, riflessi e GI di OGNI scena:
# ogni WorldEnvironment che entra nell'albero viene regolato (i valori originali restano salvati).
# I bus audio "Musica", "Effetti" e "Voci" li crea questo modulo (Forme.player/sfx li usano).

signal changed(volume: float, brightness: float)
signal closed
signal quit_requested
signal language_changed(lang: String)
signal graphics_changed

const SAVE_PATH := "user://impostazioni.cfg"
const DEF_VOLUME := 70
const DEF_BRIGHTNESS := 100
const DEF_LANG := "it"
const LINGUE := [["it", "Italiano"], ["en", "English"]]
const BRI_MIN := 40
const BRI_MAX := 150
const BUS := ["Master", "Musica", "Effetti", "Voci"]
const BUS_NOMI := ["Volume generale", "Musica", "Effetti", "Voci"]

const SCHERMI := ["Finestra", "Schermo intero", "Senza bordi"]
const RISOLUZIONI := [Vector2i(1280, 720), Vector2i(1600, 900), Vector2i(1920, 1080), Vector2i(2560, 1440), Vector2i(3840, 2160)]
const QUALITA := ["Bassa", "Media", "Alta", "Ultra"]
const FPS := [30, 60, 120, 144, 240, 0]
const DEF_GRAFICA := {"schermo": 2, "risoluzione": 2, "vsync": 1, "qualita": 2, "fps": 5, "vibrazione": 1, "mostra_fps": 0, "dialoghi": 1}

# colori (come le variabili CSS del modulo originale)
const C_BG := Color("14161f")
const C_PANEL := Color("1f2330")
const C_TEXT := Color("f2f3f7")
const C_MUTED := Color("9aa1b5")
const C_ACCENT := Color("ffb703")
const C_TRACK := Color("3a4054")

var vols := [DEF_VOLUME, 100, 100, 100]      # percentuali per BUS
var bri_pct := DEF_BRIGHTNESS
var lang := DEF_LANG
var gfx := DEF_GRAFICA.duplicate()
var on_close: Callable = Callable()
var is_open := false
var pause_mode := false

var vol_pct: int:
	get:
		return vols[0]
var volume: float:
	get:
		return vols[0] / 100.0
var brightness: float:
	get:
		return bri_pct / 100.0

var root: Control
var title: Label
var vol_sliders: Array[HSlider] = []
var vol_vals: Array[Label] = []
var bri_slider: HSlider
var bri_val: Label
var back_btn: Button
var reset_btn: Button
var quit_btn: Button
var lang_btns := {}
var selettori := {}             # chiave gfx -> Selettore
var bright_layer: CanvasLayer
var bright_rect: ColorRect
var bright_mat: ShaderMaterial
var beep_player: AudioStreamPlayer
var fps_label: Label
var note_label: Label
# in pausa: scheda COMANDI (i tasti del livello in corso) e scheda IMPOSTAZIONI
var contenuto: Control
var schede_row: HBoxContainer
var tab_comandi_btn: Button
var tab_imp_btn: Button
var comandi_box: CenterContainer
var scena_pausa := ""
var prev_focus: Control
var dragging := false
var refreshing := false
var font_bold: Font
var font_med: Font


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 100
	font_bold = _font("Poppins-Bold.ttf")
	font_med = _font("Poppins-Medium.ttf")
	_make_buses()
	_load()
	TranslationServer.add_translation(preload("res://lingua.gd").new())
	_apply_lang()
	_build_brightness()
	_build_ui()
	_build_beep()
	_build_fps()
	_refresh_ui()
	_apply()
	_apply_graphics(true)
	get_tree().node_added.connect(_on_node_added)


# ------------------------------------------------------------ API

func open(as_pause: bool = false, scena: String = "") -> void:
	pause_mode = as_pause
	title.text = "Pausa" if as_pause else "Impostazioni"
	back_btn.text = "Riprendi" if as_pause else "Indietro"
	quit_btn.visible = as_pause
	# in pausa dentro un livello si aprono prima i COMANDI di quel livello
	scena_pausa = scena if as_pause and preload("res://comandi.gd").ha(scena) else ""
	schede_row.visible = scena_pausa != ""
	_mostra_comandi(scena_pausa != "")
	_refresh_ui()
	var prev := get_viewport().gui_get_focus_owner()
	prev_focus = prev if prev != null and not root.is_ancestor_of(prev) else null
	root.visible = true
	is_open = true
	back_btn.grab_focus()


func _mostra_comandi(si: bool) -> void:
	for c in comandi_box.get_children():
		c.queue_free()
	if si:
		var g: Control = preload("res://comandi.gd").griglia(scena_pausa, 820.0, font_bold, font_med, C_ACCENT)
		comandi_box.add_child(g)
	comandi_box.visible = si
	contenuto.visible = not si
	reset_btn.visible = not si
	_stile_tab(tab_comandi_btn, si)
	_stile_tab(tab_imp_btn, not si)


func _stile_tab(b: Button, attiva: bool) -> void:
	b.add_theme_stylebox_override("normal", _box(C_ACCENT if attiva else Color(1, 1, 1, 0.06), 10))
	b.add_theme_stylebox_override("hover", _box(C_ACCENT.lightened(0.1) if attiva else Color(1, 1, 1, 0.1), 10))
	for k in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(k, Color("1a1a1a") if attiva else C_TEXT)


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
	# il cursore torna dov'era prima (es. sul pulsante IMPOSTAZIONI della home)
	if is_instance_valid(prev_focus) and prev_focus.is_visible_in_tree():
		prev_focus.grab_focus()
	prev_focus = null


# 0 = bassa, 1 = media, 2 = alta (Ultra costruisce le scene come Alta, poi alza i dettagli)
func qualita_livelli() -> int:
	return mini(int(gfx["qualita"]), 2)


# ------------------------------------------------------------ salvataggio e applicazione

func _make_buses() -> void:
	for i in range(1, BUS.size()):
		if AudioServer.get_bus_index(BUS[i]) == -1:
			AudioServer.add_bus()
			var idx := AudioServer.bus_count - 1
			AudioServer.set_bus_name(idx, BUS[i])
			AudioServer.set_bus_send(idx, "Master")


func _load() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) == OK:
		vols[0] = clampi(int(cfg.get_value("impostazioni", "volume", DEF_VOLUME)), 0, 100)
		for i in range(1, BUS.size()):
			vols[i] = clampi(int(cfg.get_value("audio", BUS[i], 100)), 0, 100)
		bri_pct = clampi(int(cfg.get_value("impostazioni", "luminosita", DEF_BRIGHTNESS)), BRI_MIN, BRI_MAX)
		lang = str(cfg.get_value("impostazioni", "lingua", DEF_LANG))
		for k in DEF_GRAFICA:
			gfx[k] = int(cfg.get_value("grafica", k, DEF_GRAFICA[k]))
		# salvataggi vecchi (prima del gioco a schermo intero di serie): si passa una volta a schermo intero
		if int(cfg.get_value("grafica", "versione", 0)) < 2:
			gfx["schermo"] = 2
			gfx["risoluzione"] = 2
	gfx["schermo"] = clampi(gfx["schermo"], 0, SCHERMI.size() - 1)
	gfx["risoluzione"] = clampi(gfx["risoluzione"], 0, RISOLUZIONI.size() - 1)
	gfx["qualita"] = clampi(gfx["qualita"], 0, QUALITA.size() - 1)
	gfx["fps"] = clampi(gfx["fps"], 0, FPS.size() - 1)
	# per le prove: LINGUA=en forza la lingua, QUALITA=0..3 la qualita', senza toccare il salvataggio
	var forced := OS.get_environment("LINGUA")
	if forced != "":
		lang = forced
	if lang != "it" and lang != "en":
		lang = DEF_LANG
	var fq := OS.get_environment("QUALITA")
	if fq != "":
		gfx["qualita"] = clampi(int(fq), 0, 3)


func _save() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("impostazioni", "volume", vols[0])
	for i in range(1, BUS.size()):
		cfg.set_value("audio", BUS[i], vols[i])
	cfg.set_value("impostazioni", "luminosita", bri_pct)
	cfg.set_value("impostazioni", "lingua", lang)
	for k in gfx:
		cfg.set_value("grafica", k, gfx[k])
	cfg.set_value("grafica", "versione", 2)
	cfg.save(SAVE_PATH)


func _apply() -> void:
	for i in BUS.size():
		var bus := AudioServer.get_bus_index(BUS[i])
		if bus < 0:
			continue
		AudioServer.set_bus_mute(bus, vols[i] <= 0)
		if vols[i] > 0:
			AudioServer.set_bus_volume_db(bus, linear_to_db(vols[i] / 100.0))
	# luminosita': sotto 100% scurisce, sopra schiarisce (tutto lo schermo, menu compresi)
	bright_layer.visible = bri_pct != 100
	bright_mat.set_shader_parameter("amount", brightness)
	Pad.vibrazione = int(gfx["vibrazione"]) == 1
	changed.emit(volume, brightness)


# ------------------------------------------------------------ grafica

func _headless() -> bool:
	return DisplayServer.get_name() == "headless"


# Schermo intero su qualsiasi monitor (2K, 4K, 1080p...): prima la finestra viene portata a coprire tutto
# lo schermo, poi passa a schermo intero. Su alcuni PC, partendo dalla finestra 1920x1080, il gioco
# restava piccolo al centro: dopo qualche fotogramma si controlla e, se serve, si rifa' il passaggio.
func _schermo_intero(modo: int) -> void:
	var scr := DisplayServer.window_get_current_screen()
	var pos := DisplayServer.screen_get_position(scr)
	var dim := DisplayServer.screen_get_size(scr)
	if DisplayServer.window_get_mode() != modo:
		if DisplayServer.window_get_mode() != DisplayServer.WINDOW_MODE_WINDOWED:
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
		DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_BORDERLESS, false)
		DisplayServer.window_set_position(pos)
		DisplayServer.window_set_size(dim)
		DisplayServer.window_set_mode(modo)
	_controlla_schermo_intero(modo, 0)


func _controlla_schermo_intero(modo: int, tentativo: int) -> void:
	for i in 4:
		await get_tree().process_frame
	if int(gfx["schermo"]) == 0:
		return
	var scr := DisplayServer.window_get_current_screen()
	var dim := DisplayServer.screen_get_size(scr)
	var win := DisplayServer.window_get_size()
	if absi(win.x - dim.x) <= 2 and absi(win.y - dim.y) <= 2:
		return
	if tentativo > 2:
		# ultimo ripiego: finestra senza bordi grande esattamente come lo schermo
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
		DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_BORDERLESS, true)
		DisplayServer.window_set_position(DisplayServer.screen_get_position(scr))
		DisplayServer.window_set_size(dim)
		return
	# non copre lo schermo: si torna in finestra a tutto schermo e si riprova
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	DisplayServer.window_set_position(DisplayServer.screen_get_position(scr))
	DisplayServer.window_set_size(dim)
	DisplayServer.window_set_mode(modo)
	_controlla_schermo_intero(modo, tentativo + 1)


func _apply_graphics(window_too: bool) -> void:
	var vp := get_tree().root
	# FPS e V-Sync
	Engine.max_fps = FPS[int(gfx["fps"])]
	if not _headless():
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if int(gfx["vsync"]) == 1 else DisplayServer.VSYNC_DISABLED)
	# finestra
	var res: Vector2i = RISOLUZIONI[int(gfx["risoluzione"])]
	if window_too and not _headless() and OS.get_environment("SHOT_MODE") == "":
		# in finestra con una risoluzione grande come lo schermo (es. 2560x1440 su un 2K): schermo intero
		if int(gfx["schermo"]) == 0 and res.x >= DisplayServer.screen_get_size(DisplayServer.window_get_current_screen()).x:
			gfx["schermo"] = 2
			if is_inside_tree() and is_open:
				_refresh_ui()
		match int(gfx["schermo"]):
			0:
				if DisplayServer.window_get_mode() != DisplayServer.WINDOW_MODE_WINDOWED:
					DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
				DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_BORDERLESS, false)
				var scr := DisplayServer.window_get_current_screen()
				var usable := DisplayServer.screen_get_usable_rect(scr)
				var sz := Vector2i(mini(res.x, usable.size.x), mini(res.y, usable.size.y))
				# mantiene il 16:9 se lo schermo e' piu' piccolo della risoluzione scelta
				sz.x = mini(sz.x, int(sz.y * 16.0 / 9.0))
				sz.y = mini(sz.y, int(sz.x * 9.0 / 16.0))
				DisplayServer.window_set_size(sz)
				DisplayServer.window_set_position(usable.position + (usable.size - sz) / 2)
			1:
				_schermo_intero(DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN)
			2:
				_schermo_intero(DisplayServer.WINDOW_MODE_FULLSCREEN)
	# risoluzione del 3D: a schermo intero quella scelta (FSR se piu' bassa dello schermo)
	var q := int(gfx["qualita"])
	var scale := 1.0
	if int(gfx["schermo"]) != 0 and not _headless():
		var scr_h := DisplayServer.screen_get_size(DisplayServer.window_get_current_screen()).y
		if scr_h > 0:
			scale = clampf(float(res.y) / float(scr_h), 0.5, 1.0)
	if q == 0:
		scale *= 0.8
	vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR if scale < 0.99 else Viewport.SCALING_3D_MODE_BILINEAR
	vp.scaling_3d_scale = scale
	# antialiasing
	vp.msaa_3d = [Viewport.MSAA_DISABLED, Viewport.MSAA_2X, Viewport.MSAA_4X, Viewport.MSAA_8X][q]
	vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA
	# ombre
	var dir_size: int = [2048, 4096, 4096, 8192][q]
	RenderingServer.directional_shadow_atlas_set_size(dir_size, true)
	vp.positional_shadow_atlas_size = [1024, 2048, 4096, 8192][q]
	var sq: int = [RenderingServer.SHADOW_QUALITY_HARD, RenderingServer.SHADOW_QUALITY_SOFT_LOW,
		RenderingServer.SHADOW_QUALITY_SOFT_MEDIUM, RenderingServer.SHADOW_QUALITY_SOFT_HIGH][q]
	RenderingServer.directional_soft_shadow_filter_set_quality(sq)
	RenderingServer.positional_soft_shadow_filter_set_quality(sq)
	# SSAO e nebbia volumetrica
	match q:
		0, 1:
			RenderingServer.environment_set_ssao_quality(RenderingServer.ENV_SSAO_QUALITY_LOW, true, 0.5, 2, 50.0, 300.0)
		2:
			RenderingServer.environment_set_ssao_quality(RenderingServer.ENV_SSAO_QUALITY_MEDIUM, true, 0.5, 2, 50.0, 300.0)
		3:
			RenderingServer.environment_set_ssao_quality(RenderingServer.ENV_SSAO_QUALITY_HIGH, false, 0.5, 3, 50.0, 300.0)
	RenderingServer.environment_set_volumetric_fog_volume_size([64, 64, 64, 128][q], [64, 64, 64, 96][q])
	RenderingServer.environment_set_volumetric_fog_filter_active(q >= 1)
	# le scene gia' aperte
	for n in get_tree().root.find_children("*", "WorldEnvironment", true, false):
		_quality_env(n)
	fps_label.visible = int(gfx["mostra_fps"]) == 1 if fps_label != null else false
	graphics_changed.emit()


func _on_node_added(n: Node) -> void:
	if n is WorldEnvironment:
		_quality_env.call_deferred(n)
	elif n.get_parent() == get_tree().root and n.scene_file_path != "":
		# ogni livello imposta il suo antialiasing: dopo il suo _ready rimettiamo quello scelto
		_apply_graphics.call_deferred(false)


const ENV_PROPS := ["ssao_enabled", "ssil_enabled", "sdfgi_enabled", "ssr_enabled", "volumetric_fog_enabled", "glow_enabled"]
const ENV_ON := [
	{"ssao_enabled": false, "ssil_enabled": false, "sdfgi_enabled": false, "ssr_enabled": false, "volumetric_fog_enabled": false, "glow_enabled": true},
	{"ssao_enabled": true, "ssil_enabled": false, "sdfgi_enabled": false, "ssr_enabled": false, "volumetric_fog_enabled": true, "glow_enabled": true},
	{"ssao_enabled": true, "ssil_enabled": true, "sdfgi_enabled": false, "ssr_enabled": true, "volumetric_fog_enabled": true, "glow_enabled": true},
	{"ssao_enabled": true, "ssil_enabled": true, "sdfgi_enabled": true, "ssr_enabled": true, "volumetric_fog_enabled": true, "glow_enabled": true},
]


func _quality_env(we: Node) -> void:
	if not is_instance_valid(we) or not (we is WorldEnvironment):
		return
	var env: Environment = (we as WorldEnvironment).environment
	if env == null:
		return
	if not env.has_meta("q_orig"):
		var o := {}
		for p in ENV_PROPS:
			o[p] = env.get(p)
		env.set_meta("q_orig", o)
	var orig: Dictionary = env.get_meta("q_orig")
	var allow: Dictionary = ENV_ON[int(gfx["qualita"])]
	for p in ENV_PROPS:
		env.set(p, bool(orig[p]) and bool(allow[p]))


func _set_gfx(key: String, v: int) -> void:
	if refreshing or int(gfx[key]) == v:
		return
	gfx[key] = v
	# scegliendo "Finestra" con una risoluzione grande come lo schermo, la finestra torna a 1920x1080
	if key == "schermo" and v == 0 and not _headless():
		var sw := DisplayServer.screen_get_size(DisplayServer.window_get_current_screen()).x
		while int(gfx["risoluzione"]) > 0 and RISOLUZIONI[int(gfx["risoluzione"])].x >= sw:
			gfx["risoluzione"] = int(gfx["risoluzione"]) - 1
		_refresh_ui()
	_save()
	if key == "dialoghi":
		return
	if key == "vibrazione":
		_apply()
		if v == 1:
			Pad.vibra(0.4, 0.6, 0.25)
		return
	_apply_graphics(key == "schermo" or key == "risoluzione")
	if key == "qualita":
		_toast_quality()


func _toast_quality() -> void:
	# le luci e gli oggetti dei livelli si scelgono quando il livello parte
	if pause_mode:
		note_label.text = tr("La qualità completa si applica dal prossimo livello.")
		note_label.modulate.a = 1.0
		create_tween().tween_property(note_label, "modulate:a", 0.0, 1.2).set_delay(2.0)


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
	for i in vol_sliders.size():
		vol_sliders[i].value = vols[i]
		vol_vals[i].text = "%d%%" % vols[i]
	bri_slider.value = bri_pct
	for k in selettori:
		selettori[k].value = int(gfx[k])
	refreshing = false
	bri_val.text = "%d%%" % bri_pct
	for k in lang_btns:
		var b: Button = lang_btns[k]
		b.set_pressed_no_signal(k == lang)


func _on_volume(v: float, i: int) -> void:
	if refreshing:
		return
	vols[i] = int(v)
	vol_vals[i].text = "%d%%" % vols[i]
	_apply()
	_save()
	if not dragging:
		_beep(i)   # da tastiera, controller o click sulla barra: si sente subito il volume


func _on_brightness(v: float) -> void:
	if refreshing:
		return
	bri_pct = int(v)
	bri_val.text = "%d%%" % bri_pct
	_apply()
	_save()


func _reset() -> void:
	vols = [DEF_VOLUME, 100, 100, 100]
	bri_pct = DEF_BRIGHTNESS
	var old_screen := int(gfx["schermo"])
	var old_res := int(gfx["risoluzione"])
	gfx = DEF_GRAFICA.duplicate()
	_refresh_ui()
	_apply()
	_apply_graphics(old_screen != int(gfx["schermo"]) or old_res != int(gfx["risoluzione"]))
	_save()


func _input(event: InputEvent) -> void:
	var ev := event as InputEventKey
	# F11 o ALT+INVIO: schermo intero / finestra, in qualsiasi momento
	if ev != null and ev.pressed and not ev.echo and (ev.keycode == KEY_F11 or (ev.alt_pressed and ev.keycode in [KEY_ENTER, KEY_KP_ENTER])):
		get_viewport().set_input_as_handled()
		gfx["schermo"] = 0 if int(gfx["schermo"]) != 0 else 2
		if int(gfx["schermo"]) == 0 and int(gfx["risoluzione"]) >= 3:
			gfx["risoluzione"] = 2
		if is_open:
			_refresh_ui()
		_apply_graphics(true)
		_save()
		return
	if not is_open:
		return
	if ev != null and ev.pressed and not ev.echo and ev.keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		close()


func _build_fps() -> void:
	fps_label = Label.new()
	fps_label.position = Vector2(8, 4)
	fps_label.add_theme_font_override("font", font_bold)
	fps_label.add_theme_font_size_override("font_size", 14)
	fps_label.add_theme_color_override("font_color", Color(0.7, 1.0, 0.6))
	fps_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	fps_label.add_theme_constant_override("outline_size", 4)
	fps_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fps_label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	fps_label.visible = false
	add_child(fps_label)


func _process(_delta: float) -> void:
	if fps_label.visible:
		fps_label.text = "%d FPS" % Engine.get_frames_per_second()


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


func _beep(i: int = 0) -> void:
	if vols[0] > 0 and vols[i] > 0:
		beep_player.bus = BUS[i]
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
	s.custom_minimum_size = Vector2(0, 26)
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
	if s in vol_sliders:
		_beep(vol_sliders.find(s))   # lasciato lo slider del volume: si sente il livello scelto


func _row(parent: Node, txt: String, slider: HSlider) -> Label:
	var row := VBoxContainer.new()
	row.add_theme_constant_override("separation", 2)
	parent.add_child(row)
	var head := HBoxContainer.new()
	row.add_child(head)
	var l := Label.new()
	l.text = txt
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.add_theme_font_override("font", font_bold)
	l.add_theme_font_size_override("font_size", 15)
	l.add_theme_color_override("font_color", C_TEXT)
	head.add_child(l)
	var v := Label.new()
	v.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	v.add_theme_font_override("font", font_bold)
	v.add_theme_font_size_override("font_size", 15)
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
		b.custom_minimum_size = Vector2(0, 48)
		b.add_theme_font_override("font", font_bold)
		b.add_theme_font_size_override("font_size", 18)
		b.add_theme_stylebox_override("normal", _box(C_ACCENT, 12))
		b.add_theme_stylebox_override("hover", _box(C_ACCENT.lightened(0.15), 12))
		b.add_theme_stylebox_override("pressed", _box(C_ACCENT.darkened(0.15), 12))
		for k in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
			b.add_theme_color_override(k, Color("1a1a1a"))
	else:
		b.custom_minimum_size = Vector2(0, 40)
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
	row.add_theme_constant_override("separation", 6)
	parent.add_child(row)
	var l := Label.new()
	l.text = "Lingua"
	l.add_theme_font_override("font", font_bold)
	l.add_theme_font_size_override("font_size", 15)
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
		b.custom_minimum_size = Vector2(0, 38)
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




func _section(parent: Node, txt: String) -> void:
	var l := Label.new()
	l.text = txt
	l.add_theme_font_override("font", font_bold)
	l.add_theme_font_size_override("font_size", 13)
	l.add_theme_color_override("font_color", C_ACCENT)
	parent.add_child(l)
	var line := ColorRect.new()
	line.color = Color(1, 1, 1, 0.08)
	line.custom_minimum_size = Vector2(0, 1)
	parent.add_child(line)


func _selector(parent: Node, key: String, txt: String, values: Array, translate: bool = true) -> void:
	var s := Selettore.new()
	s.setup(txt, values, font_bold, font_med, translate)
	s.value_changed.connect(func(v): _set_gfx(key, v))
	parent.add_child(s)
	selettori[key] = s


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
	card.custom_minimum_size = Vector2(900, 0)
	var cs := _box(C_PANEL, 18)
	cs.content_margin_left = 30
	cs.content_margin_right = 30
	cs.content_margin_top = 20
	cs.content_margin_bottom = 22
	cs.shadow_color = Color(0, 0, 0, 0.45)
	cs.shadow_size = 20
	cs.shadow_offset = Vector2(0, 10)
	card.add_theme_stylebox_override("panel", cs)
	center.add_child(card)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 16)
	card.add_child(col)

	title = Label.new()
	title.text = "Impostazioni"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_override("font", font_bold)
	title.add_theme_font_size_override("font_size", 26)
	title.add_theme_color_override("font_color", C_TEXT)
	col.add_child(title)

	schede_row = HBoxContainer.new()
	schede_row.alignment = BoxContainer.ALIGNMENT_CENTER
	schede_row.add_theme_constant_override("separation", 10)
	schede_row.visible = false
	col.add_child(schede_row)
	for nome in ["COMANDI", "IMPOSTAZIONI"]:
		var tb := Button.new()
		tb.text = nome
		tb.custom_minimum_size = Vector2(200, 38)
		tb.focus_mode = Control.FOCUS_ALL
		tb.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		tb.add_theme_font_override("font", font_bold)
		tb.add_theme_font_size_override("font_size", 16)
		schede_row.add_child(tb)
		if nome == "COMANDI":
			tab_comandi_btn = tb
			tb.pressed.connect(func(): _mostra_comandi(true))
		else:
			tab_imp_btn = tb
			tb.pressed.connect(func(): _mostra_comandi(false))
	comandi_box = CenterContainer.new()
	comandi_box.custom_minimum_size = Vector2(840, 0)
	comandi_box.visible = false
	col.add_child(comandi_box)
	var cols := HBoxContainer.new()
	cols.add_theme_constant_override("separation", 40)
	col.add_child(cols)
	contenuto = cols
	var left := VBoxContainer.new()
	left.add_theme_constant_override("separation", 9)
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.size_flags_stretch_ratio = 1.0
	cols.add_child(left)
	var right := VBoxContainer.new()
	right.add_theme_constant_override("separation", 9)
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.size_flags_stretch_ratio = 1.15
	cols.add_child(right)

	# ---- colonna sinistra: audio, luminosita', lingua
	_section(left, "AUDIO")
	for i in BUS.size():
		var s := _slider(0, 100)
		var v := _row(left, BUS_NOMI[i], s)
		s.value_changed.connect(_on_volume.bind(i))
		vol_sliders.append(s)
		vol_vals.append(v)
	_section(left, "SCHERMO")
	bri_slider = _slider(BRI_MIN, BRI_MAX)
	bri_val = _row(left, "Luminosità", bri_slider)
	bri_slider.value_changed.connect(_on_brightness)
	_build_lang_row(left)
	_section(left, "GIOCO")
	_selector(left, "dialoghi", "Pausa per i dialoghi", ["No", "Sì"])

	# ---- colonna destra: grafica e controller
	_section(right, "GRAFICA")
	_selector(right, "schermo", "Modalità", SCHERMI)
	var res_names: Array = []
	for r in RISOLUZIONI:
		res_names.append("%d × %d" % [r.x, r.y])
	_selector(right, "risoluzione", "Risoluzione", res_names, false)
	_selector(right, "qualita", "Qualità grafica", QUALITA)
	_selector(right, "vsync", "V-Sync", ["No", "Sì"])
	var fps_names: Array = []
	for f in FPS:
		fps_names.append(str(f) if f > 0 else "Nessuno")
	_selector(right, "fps", "Limite FPS", fps_names)
	_selector(right, "mostra_fps", "Mostra FPS", ["No", "Sì"])
	_section(right, "CONTROLLER")
	_selector(right, "vibrazione", "Vibrazione", ["No", "Sì"])
	note_label = Label.new()
	note_label.add_theme_font_override("font", font_med)
	note_label.add_theme_font_size_override("font_size", 13)
	note_label.add_theme_color_override("font_color", C_MUTED)
	note_label.modulate.a = 0.0
	right.add_child(note_label)

	var btns := HBoxContainer.new()
	btns.add_theme_constant_override("separation", 14)
	col.add_child(btns)
	reset_btn = _button(btns, "Ripristina predefiniti", false)
	reset_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	reset_btn.pressed.connect(_reset)
	back_btn = _button(btns, "Indietro", true)
	back_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	back_btn.size_flags_stretch_ratio = 1.4
	back_btn.pressed.connect(close)
	quit_btn = _button(btns, "Esci al menu", false)
	quit_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	quit_btn.pressed.connect(func(): quit_requested.emit())
	quit_btn.visible = false


# Riga "Nome      < valore >": frecce sinistra/destra (tastiera o controller) o click sulle freccette.
class Selettore extends Button:
	signal value_changed(v: int)
	var values: Array = []
	var value := 0:
		set(v):
			value = v
			if val_label != null:
				val_label.text = (tr(str(values[v])) if translate else str(values[v])) if v < values.size() else ""
	var translate := true
	var name_label: Label
	var val_label: Label

	func setup(txt: String, vals: Array, fb: Font, fm: Font, tr_values: bool) -> void:
		values = vals
		translate = tr_values
		custom_minimum_size = Vector2(0, 38)
		focus_mode = Control.FOCUS_ALL
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		var n := StyleBoxFlat.new()
		n.bg_color = Color(1, 1, 1, 0.035)
		n.set_corner_radius_all(10)
		n.anti_aliasing = true
		var h := n.duplicate() as StyleBoxFlat
		h.bg_color = Color(1, 1, 1, 0.07)
		var f := n.duplicate() as StyleBoxFlat
		f.bg_color = Color(1, 1, 1, 0.07)
		f.border_color = Color("ffb703")
		f.set_border_width_all(2)
		add_theme_stylebox_override("normal", n)
		add_theme_stylebox_override("hover", h)
		add_theme_stylebox_override("pressed", h)
		add_theme_stylebox_override("focus", f)
		var hb := HBoxContainer.new()
		hb.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		hb.offset_left = 12
		hb.offset_right = -6
		hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(hb)
		name_label = Label.new()
		name_label.text = txt
		name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		name_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		name_label.add_theme_font_override("font", fb)
		name_label.add_theme_font_size_override("font_size", 15)
		name_label.add_theme_color_override("font_color", Color("f2f3f7"))
		hb.add_child(name_label)
		hb.add_child(_arrow(-1))
		val_label = Label.new()
		val_label.custom_minimum_size = Vector2(150, 0)
		val_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		val_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		val_label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		val_label.add_theme_font_override("font", fm)
		val_label.add_theme_font_size_override("font_size", 15)
		val_label.add_theme_color_override("font_color", Color("ffb703"))
		hb.add_child(val_label)
		hb.add_child(_arrow(1))
		value = 0
		pressed.connect(func(): _step(1))

	func _notification(what: int) -> void:
		if what == NOTIFICATION_TRANSLATION_CHANGED and val_label != null:
			value = value

	func _arrow(d: int) -> Button:
		var b := Button.new()
		b.focus_mode = Control.FOCUS_NONE
		b.flat = true
		b.custom_minimum_size = Vector2(28, 0)
		b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		var tri := Polygon2D.new()
		var x := 14.0
		tri.polygon = PackedVector2Array([Vector2(x + 5 * d, 19), Vector2(x - 4 * d, 13), Vector2(x - 4 * d, 25)])
		tri.color = Color(1, 1, 1, 0.7)
		b.add_child(tri)
		b.pressed.connect(func(): _step(d))
		return b

	func _step(d: int) -> void:
		var v := wrapi(value + d, 0, values.size())
		value = v
		value_changed.emit(v)

	func _gui_input(event: InputEvent) -> void:
		if event.is_action_pressed("ui_left", true):
			_step(-1)
			accept_event()
		elif event.is_action_pressed("ui_right", true):
			_step(1)
			accept_event()
