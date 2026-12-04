extends Node
var f := 0
var sc
func _ready():
	sc = load("res://paradiso3d.tscn").instantiate()
	add_child(sc)
func _tap(k: int):
	var e := InputEventKey.new(); e.keycode = k; e.physical_keycode = k; e.pressed = true; Input.parse_input_event(e)
	var e2 := InputEventKey.new(); e2.keycode = k; e2.physical_keycode = k; e2.pressed = false; Input.parse_input_event(e2)
func _shot(nome: String):
	get_viewport().get_texture().get_image().save_png(OS.get_environment("OUT") + "/" + nome + ".png")
	print("SALVATA ", nome)
func _process(_d):
	f += 1
	if f == 20: _tap(KEY_ENTER)
	if f == 25: sc.t_play = 65.5
	if f == 80: _shot("par_mamma2")
	if f == 82: sc.t_play = 95.8
	if f == 220: _shot("par_fine2")
	if f == 225: get_tree().quit()
