extends Node
var f := 0
var sc
func _ready():
	sc = load("res://purgatorio3d.tscn").instantiate()
	add_child(sc)
func _tap(k: int):
	var e := InputEventKey.new(); e.keycode = k; e.physical_keycode = k; e.pressed = true; Input.parse_input_event(e)
	var e2 := InputEventKey.new(); e2.keycode = k; e2.physical_keycode = k; e2.pressed = false; Input.parse_input_event(e2)
func _shot(nome: String):
	get_viewport().get_texture().get_image().save_png(OS.get_environment("OUT") + "/" + nome + ".png")
	print("SALVATA ", nome)
func _good():
	_tap([KEY_A, KEY_S, KEY_D][sc.good_slot])
func _vai(k: int):
	sc.cornice = k; sc.cam.transform = sc._cam_at(k); sc._place_angel(k); sc._new_riddle()
func _process(_d):
	f += 1
	if f == 15: _shot("pur_intro")
	if f == 20: _tap(KEY_ENTER)
	if f == 60: _shot("pur_enigma")
	if f == 62: _good()
	if f == 72: _shot("pur_giusto")
	if f == 190: _shot("pur_cornice2")
	if f == 195: _vai(3)
	if f == 200: _tap(KEY_A)
	if f == 205: _tap(KEY_SPACE)
	if f == 240: _tap(KEY_SPACE)
	if f == 275: _tap(KEY_S)
	if f == 280: _tap(KEY_SPACE)
	if f == 300: _shot("pur_fiume")
	if f == 318: _tap(KEY_A)
	if f == 320: _tap(KEY_SPACE)
	if f == 357: _tap(KEY_D)
	if f == 360: _tap(KEY_SPACE)
	if f == 395: _tap(KEY_SPACE)
	if f == 430: _tap(KEY_A)
	if f == 432: _tap(KEY_SPACE)
	if f == 470: _shot("pur_fiume_ok")
	if f == 480: print("cornice dopo fiume ", sc.cornice, " fase ", sc.phase, " fall ", sc.fall)
	if f == 520: _vai(6)
	if f == 540: _good()
	if f == 690: _shot("pur_fine")
	if f == 695: get_tree().quit()
