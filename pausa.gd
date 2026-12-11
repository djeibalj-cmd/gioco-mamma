extends CanvasLayer
# MODULO PAUSA (autoload "Pausa", sempre attivo anche in pausa)
# Versione Godot del modulo pausa.html.
#
# COME SI USA NEL GIOCO (vale per TUTTI i livelli):
# - Quando la partita inizia:       Pausa.start()
# - Quando finisce o si esce:       Pausa.stop()
# ESC durante la partita (o il pulsante "II" in alto) mette in pausa e apre le Impostazioni
# in modalita' pausa. Chiudendole ("Riprendi" o ESC) il gioco riprende; "Esci al menu"
# torna alla schermata iniziale.
# La pausa usa get_tree().paused: si fermano da soli _process, timer, tween, fisica e
# suoni dei livelli, quindi il tempo di gioco non avanza e non ci sono salti al ritorno.

signal paused_changed(is_paused: bool)

const HOME_SCENE := "res://home3d.tscn"

var active := false
var paused := false
var prev_on_close: Callable = Callable()
var prev_mouse: Input.MouseMode = Input.MOUSE_MODE_VISIBLE
var btn: Button


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 90
	_build_button()
	Impostazioni.quit_requested.connect(_exit_to_menu)


# pos/size: dove mettere il pulsante "II" (di default a sinistra della barra dell'ansia dell'HUD 3D)
func start(pos: Vector2 = Vector2(864, 35), size: float = 48.0) -> void:
	if paused:
		_unpause()
	active = true
	btn.position = pos
	btn.size = Vector2(size, size)
	btn.pivot_offset = btn.size * 0.5
	(btn.get_theme_stylebox("normal") as StyleBoxFlat).set_corner_radius_all(int(size * 0.5))
	(btn.get_theme_stylebox("hover") as StyleBoxFlat).set_corner_radius_all(int(size * 0.5))
	btn.visible = true


func stop() -> void:
	if paused:
		Impostazioni.hide_silent()
		_unpause()
	active = false
	btn.visible = false


func pause() -> void:
	if not active or paused:
		return
	paused = true
	prev_mouse = Input.mouse_mode
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	# chiudendo le Impostazioni si riprende il gioco (poi si rimette il comportamento di prima)
	prev_on_close = Impostazioni.on_close
	Impostazioni.on_close = resume
	get_tree().paused = true
	btn.visible = false
	paused_changed.emit(true)
	var sc := get_tree().current_scene
	Impostazioni.open(true, sc.scene_file_path.get_file().get_basename() if sc != null else "")


func resume() -> void:
	if not paused:
		return
	_unpause()
	btn.visible = active


func _unpause() -> void:
	paused = false
	Impostazioni.on_close = prev_on_close
	prev_on_close = Callable()
	get_tree().paused = false
	Input.mouse_mode = prev_mouse
	paused_changed.emit(false)


func _exit_to_menu() -> void:
	stop()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_tree().change_scene_to_file(HOME_SCENE)


# ESC viene intercettato prima dei livelli: se la partita e' in corso mette in pausa;
# se e' gia' in pausa lo lascia alle Impostazioni (che si chiudono e fanno riprendere).
func _input(event: InputEvent) -> void:
	var ev := event as InputEventKey
	if ev == null or not ev.pressed or ev.echo or ev.keycode != KEY_ESCAPE:
		return
	if active and not paused:
		get_viewport().set_input_as_handled()
		pause()


func _notification(what: int) -> void:
	# se la finestra perde il focus (alt-tab) durante la partita, si mette in pausa da sola
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and active and not paused:
		pause()


func _build_button() -> void:
	btn = Button.new()
	btn.focus_mode = Control.FOCUS_NONE
	btn.tooltip_text = "Pausa (ESC)"
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var n := StyleBoxFlat.new()
	n.bg_color = Color(20 / 255.0, 22 / 255.0, 31 / 255.0, 0.75)
	n.set_corner_radius_all(24)
	n.anti_aliasing = true
	var h := n.duplicate() as StyleBoxFlat
	h.bg_color = Color(0.16, 0.17, 0.23, 0.9)
	h.border_color = Color("ffb703")
	h.set_border_width_all(2)
	btn.add_theme_stylebox_override("normal", n)
	btn.add_theme_stylebox_override("hover", h)
	btn.add_theme_stylebox_override("pressed", h)
	btn.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	btn.pressed.connect(pause)
	btn.visible = false
	add_child(btn)
	# simbolo "II" disegnato con due barrette (non dipende dai caratteri del font)
	for i in 2:
		var bar := ColorRect.new()
		bar.color = Color.WHITE
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bar.anchor_left = 0.5
		bar.anchor_right = 0.5
		bar.anchor_top = 0.5
		bar.anchor_bottom = 0.5
		var x := -7.0 if i == 0 else 2.0
		bar.offset_left = x
		bar.offset_right = x + 5.0
		bar.offset_top = -9.0
		bar.offset_bottom = 9.0
		btn.add_child(bar)
