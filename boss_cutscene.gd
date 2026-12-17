extends Node
# CUTSCENE D'INGRESSO DEI BOSS (circa 3 secondi), uguale per tutti i boss (livelli 5, 10, 13, 14, 15).
# La camera parte da dove guarda il giocatore, vola sul boss e lo inquadra dal basso mentre ruggisce/urla;
# entrano le bande nere da film, flash, il nome del boss "sbatte" sullo schermo con il soprannome e una battuta.
# Alla fine si torna alla camera di gioco e parte on_done.
# Si salta con INVIO, SPAZIO, ESC o clic (sul controller A / START, che il Pad traduce in quei tasti).
#
# Uso (dal livello):
#   var c := BossCutscene.new()
#   c.boss = nodo_del_boss          # Node3D, piedi a y = 0 locale
#   c.from_cam = cam                # camera di gioco: la cutscene parte da li' e ci torna
#   c.nome = "LUCIFERO"; c.titolo = "Imperatore del Doloroso Regno"; c.battuta = "«...»"
#   c.colore = Color(1, 0.3, 0.15)
#   c.on_roar = func(): luc.play("roar")      # quando il boss "si presenta" (urlo, ruggito...)
#   c.on_done = func(): ...                   # quando finisce (o viene saltata)
#   c.nascondi = [hud, ui_layer]              # interfacce da nascondere durante la cutscene
#   add_child(c)

const Forme := preload("res://forme.gd")

const DUR := 3.3          # durata totale
const T_VOLO := 1.0       # la camera arriva sul boss
const T_ROAR := 0.95      # il boss si presenta: flash, scossa, nome
const W := 1280.0
const H := 720.0
const BAR := 78.0

var boss: Node3D
var from_cam: Camera3D
var nome := ""
var titolo := ""
var battuta := ""
var colore := Color(1.0, 0.35, 0.2)
var altezza := 0.0          # altezza del boss in metri (0 = la misura da solo dalle mesh)
var lato := 1.0             # da che parte gira la camera attorno al boss (+1 / -1)
var vicino := 1.0           # >1 = camera piu' lontana, <1 = piu' vicina
var quota := 1.0            # >1 = camera piu' alta (guarda giu': si vede il pavimento dietro, non il cielo vuoto)
var mira := 0.84            # a che altezza del boss guarda la camera alla fine (frazione dell'altezza)
var fronte := false         # true = la camera va davanti al viso del boss (non dalla parte del giocatore)
var suono := ""             # verso del boss al momento del flash
var suono_db := 0.0
var suono_pitch := 1.0
var on_roar: Callable
var on_done: Callable
var nascondi: Array = []

var t := 0.0
var cam: Camera3D
var ui: Control
var finito := false
var roared := false
var nascosti: Array = []
var font: Font
var font_m: Font
var _rng := RandomNumberGenerator.new()

# geometria della ripresa
var b0 := Vector3.ZERO
var h := 1.7
var p0 := Vector3.ZERO
var look0 := Vector3.ZERO
var c1 := Vector3.ZERO
var p1 := Vector3.ZERO
var p2 := Vector3.ZERO
var l1 := Vector3.ZERO
var l2 := Vector3.ZERO
var fov0 := 70.0
var su := Vector3.UP
var side := Vector3.RIGHT


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	_rng.randomize()
	font = load("res://assets/font/Poppins-Bold.ttf")
	font_m = load("res://assets/font/Poppins-Medium.ttf")
	# anche il pulsante tondo della pausa (autoload Pausa) sparisce durante la cutscene
	var pz := get_node_or_null("/root/Pausa")
	if pz != null and pz.get("btn") != null:
		nascondi.append(pz.get("btn"))
	for n in nascondi:
		if n != null and is_instance_valid(n) and n.get("visible") == true:
			n.set("visible", false)
			nascosti.append(n)
	_calcola_ripresa()
	cam = Camera3D.new()
	cam.fov = fov0
	cam.near = 0.05
	cam.far = from_cam.far if from_cam != null else 400.0
	get_parent().add_child(cam)
	cam.global_position = p0
	cam.look_at(look0, Vector3.UP)
	cam.make_current()
	var lay := CanvasLayer.new()
	lay.layer = 60
	add_child(lay)
	ui = Control.new()
	ui.size = Vector2(W, H)
	ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.draw.connect(_disegna)
	lay.add_child(ui)
	Forme.sfx(get_parent(), "tuono.wav", -8.0, 0.7)


func _calcola_ripresa() -> void:
	b0 = boss.global_position
	h = altezza if altezza > 0.0 else _misura_altezza()
	h = maxf(h, 1.0)
	if from_cam != null:
		p0 = from_cam.global_position
		look0 = p0 - from_cam.global_transform.basis.z * 10.0
		fov0 = from_cam.fov
	else:
		p0 = b0 + Vector3(0, h, h * 3.0)
		look0 = b0
	# la camera sta dalla parte del giocatore: il boss guarda li'
	var f := Vector3(p0.x - b0.x, 0.0, p0.z - b0.z)
	if fronte or f.length() < 0.01:
		f = boss.global_transform.basis.z
		f.y = 0.0
	f = f.normalized()
	side = f.cross(Vector3.UP).normalized() * lato
	var d := vicino
	# 1) di tre quarti, a mezza altezza   2) davanti, dal basso, vicino al viso
	p1 = b0 + f * (1.55 * h * d) + side * (0.75 * h * d) + su * (minf(0.42 * quota, 1.1) * h)
	p2 = b0 + f * (0.95 * h * d) + side * (0.28 * h * d) + su * (minf(0.38 * quota, 1.0) * h)
	l1 = b0 + su * (minf(0.62, mira) * h)
	l2 = b0 + su * (mira * h)
	# punto di controllo del volo: un arco alto che passa di lato
	c1 = p0.lerp(p1, 0.5) + su * (0.35 * h) + side * (0.6 * h * d)


func _misura_altezza() -> float:
	var top := -INF
	var stack: Array = [boss]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		if n is VisualInstance3D and (n as Node3D).is_visible_in_tree() and not (n is Light3D):
			var vi := n as VisualInstance3D
			var bb := vi.get_aabb()
			if bb.size.length() > 0.0:
				var gb: AABB = vi.global_transform * bb
				top = maxf(top, gb.end.y)
		for c in n.get_children():
			stack.append(c)
	if top == -INF:
		return 1.7
	return top - boss.global_position.y


func _process(delta: float) -> void:
	if finito:
		return
	t += delta
	if not roared and t >= T_ROAR:
		roared = true
		if on_roar.is_valid():
			on_roar.call()
		if suono != "":
			Forme.sfx(get_parent(), suono, suono_db, suono_pitch)
		Forme.sfx(get_parent(), "atterraggio.wav", -3.0, 0.55)
		var pad := get_node_or_null("/root/Pad")
		if pad != null and pad.has_method("vibra"):
			pad.vibra(0.7, 0.9, 0.35)
	_muovi_camera()
	ui.queue_redraw()
	if t >= DUR:
		_fine()


func _muovi_camera() -> void:
	var pos: Vector3
	var look: Vector3
	var fov: float
	if t < T_VOLO:
		var u := _smooth(t / T_VOLO)
		# bezier quadratica: dagli occhi del giocatore al tre quarti del boss
		pos = p0.lerp(c1, u).lerp(c1.lerp(p1, u), u)
		look = look0.lerp(l1, _smooth(clampf(t / (T_VOLO * 0.7), 0.0, 1.0)))
		fov = lerpf(fov0, 52.0, u)
	else:
		var v := 1.0 - pow(1.0 - clampf((t - T_VOLO) / (DUR - T_VOLO), 0.0, 1.0), 2.0)
		pos = p1.lerp(p2, v)
		look = l1.lerp(l2, v)
		fov = lerpf(52.0, 40.0, v)
	# scossa dopo il ruggito
	if t >= T_ROAR:
		var a := 0.035 * h * exp(-(t - T_ROAR) * 3.2)
		pos += side * sin(t * 57.0) * a + su * sin(t * 43.0 + 1.3) * a * 0.7
	cam.global_position = pos
	# il boss guarda dritto in camera (cioe' te)
	if boss.get("look_at_pos") != null:
		boss.set("look_at_pos", pos)
	var rag = boss.get("rag")
	if rag != null and rag.get("look_target") != null:
		rag.set("look_target", pos)
		rag.set("attention", 1.0)
	if pos.distance_to(look) > 0.01:
		cam.look_at(look, Vector3.UP)
	cam.fov = fov


func _smooth(x: float) -> float:
	x = clampf(x, 0.0, 1.0)
	return x * x * x * (x * (x * 6.0 - 15.0) + 10.0)


func _input(event: InputEvent) -> void:
	if finito:
		return
	var k := event as InputEventKey
	# ESC salta la cutscene (e non apre la pausa / il menu sotto)
	var esc := k != null and k.pressed and not k.echo and k.keycode == KEY_ESCAPE
	if esc:
		get_viewport().set_input_as_handled()
	if t < 0.35:
		return
	var salta := esc
	if k != null and k.pressed and not k.echo and k.keycode in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE]:
		salta = true
	var mb := event as InputEventMouseButton
	if mb != null and mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
		salta = true
	if salta:
		get_viewport().set_input_as_handled()
		if not roared and on_roar.is_valid():
			roared = true
			on_roar.call()
		_fine()


func _fine() -> void:
	if finito:
		return
	finito = true
	if from_cam != null and is_instance_valid(from_cam):
		from_cam.make_current()
	if cam != null:
		cam.queue_free()
	for n in nascosti:
		if is_instance_valid(n):
			n.set("visible", true)
	if on_done.is_valid():
		on_done.call()
	queue_free()


# ------------------------------------------------------------ grafica

func _disegna() -> void:
	var out := clampf((DUR - t) / 0.25, 0.0, 1.0)          # tutto sparisce negli ultimi 0.25 s
	var bar := BAR * _smooth(t / 0.35) * (0.4 + 0.6 * out)
	# vignetta rossa che pulsa dopo il ruggito
	if t >= T_ROAR:
		var pulse := (0.55 + 0.45 * sin((t - T_ROAR) * 9.0)) * exp(-(t - T_ROAR) * 0.8) * out
		var cv := Color(colore.r * 0.55, 0.0, 0.0, 0.45 * pulse)
		var cz := Color(cv.r, 0.0, 0.0, 0.0)
		var m := 260.0
		ui.draw_polygon(PackedVector2Array([Vector2(0, 0), Vector2(m, 0), Vector2(m, H), Vector2(0, H)]), PackedColorArray([cv, cz, cz, cv]))
		ui.draw_polygon(PackedVector2Array([Vector2(W - m, 0), Vector2(W, 0), Vector2(W, H), Vector2(W - m, H)]), PackedColorArray([cz, cv, cv, cz]))
	# bande nere
	ui.draw_rect(Rect2(0, 0, W, bar), Color(0, 0, 0, 1))
	ui.draw_rect(Rect2(0, H - bar, W, bar), Color(0, 0, 0, 1))
	if t >= T_ROAR:
		var tt := t - T_ROAR
		var jx := 0.0
		var jy := 0.0
		if tt < 0.4:
			jx = _rng.randf_range(-6.0, 6.0) * (1.0 - tt / 0.4)
			jy = _rng.randf_range(-4.0, 4.0) * (1.0 - tt / 0.4)
		# etichetta BOSS
		var a_tag := clampf(tt / 0.12, 0.0, 1.0) * out
		var tag := tr("BOSS")
		var tag_w := font.get_string_size(tag, HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x
		var tag_r := Rect2(72 + jx, 478 + jy, tag_w + 28, 36)
		ui.draw_rect(tag_r, Color(colore.r, colore.g, colore.b, a_tag))
		ui.draw_rect(tag_r, Color(0.08, 0.02, 0.02, a_tag), false, 3.0)
		ui.draw_string(font, Vector2(tag_r.position.x + 14, tag_r.position.y + 27), tag, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color(1, 1, 1, a_tag))
		# NOME: sbatte da grande a normale
		var size := 92
		var nm := tr(nome)
		var nw := font.get_string_size(nm, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
		var fit := minf(1.0, 1120.0 / maxf(nw, 1.0))
		var slam := 1.0 + 0.9 * pow(1.0 - clampf(tt / 0.16, 0.0, 1.0), 2.0)
		var sc := fit * slam
		var a_nm := clampf(tt / 0.08, 0.0, 1.0) * out
		var base := Vector2(68 + jx, 592 + jy)
		ui.draw_set_transform(base, -0.035, Vector2(sc, sc))
		ui.draw_string_outline(font, Vector2(6, 8), nm, HORIZONTAL_ALIGNMENT_LEFT, -1, size, 14, Color(0, 0, 0, 0.45 * a_nm))
		ui.draw_string_outline(font, Vector2.ZERO, nm, HORIZONTAL_ALIGNMENT_LEFT, -1, size, 14, Color(0.09, 0.03, 0.03, a_nm))
		ui.draw_string(font, Vector2.ZERO, nm, HORIZONTAL_ALIGNMENT_LEFT, -1, size, Color(colore.r, colore.g, colore.b, a_nm))
		ui.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		# soprannome
		var a_ti := clampf((tt - 0.22) / 0.2, 0.0, 1.0) * out
		if a_ti > 0.0:
			var x := 74.0 - 30.0 * (1.0 - a_ti)
			var ti := tr(titolo)
			ui.draw_string_outline(font, Vector2(x, 632), ti, HORIZONTAL_ALIGNMENT_LEFT, -1, 28, 8, Color(0.06, 0.02, 0.02, a_ti))
			ui.draw_string(font, Vector2(x, 632), ti, HORIZONTAL_ALIGNMENT_LEFT, -1, 28, Color(1.0, 0.96, 0.9, a_ti))
		# battuta, a macchina da scrivere nella banda in basso
		var bt := tr(battuta)
		var n := int(clampf((tt - 0.45) * 48.0, 0.0, float(bt.length())))
		if n > 0:
			var s := bt.substr(0, n)
			var bw := font_m.get_string_size(bt, HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x
			var bx := (W - bw) * 0.5
			ui.draw_string(font_m, Vector2(bx, H - bar * 0.5 + 9), s, HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color(1, 1, 1, out))
		# flash bianco del ruggito
		var fl := clampf(1.0 - tt / 0.22, 0.0, 1.0)
		if fl > 0.0:
			ui.draw_rect(Rect2(0, 0, W, H), Color(1, 0.97, 0.9, 0.75 * fl * fl))
	# come saltarla
	var a_hint := clampf((t - 0.5) / 0.3, 0.0, 1.0) * 0.55 * out
	if a_hint > 0.0:
		var hint := tr("INVIO / ESC  salta")
		var hw := font_m.get_string_size(hint, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x
		ui.draw_string(font_m, Vector2(W - hw - 28, bar * 0.5 + 6), hint, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(1, 1, 1, a_hint))
