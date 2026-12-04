extends Node
var f := 0
var sc
func _ready():
	sc = load("res://dentista3d.tscn").instantiate()
	add_child(sc)
func _key(k: int, down: bool):
	var e := InputEventKey.new(); e.keycode = k; e.physical_keycode = k; e.pressed = down; Input.parse_input_event(e)
func _shot(nome: String):
	get_viewport().get_texture().get_image().save_png(OS.get_environment("OUT") + "/" + nome + ".png")
	print("SALVATA ", nome)
func _process(_d):
	f += 1
	if f == 20: _shot("den_intro")
	if f == 30: _key(KEY_ENTER, true)
	if f == 31: _key(KEY_ENTER, false)
	if f == 60: _shot("den_gioco")
	if f == 62:
		sc.nerve_cool = 0.0
	if f == 66: _shot("den_nervo")
	if f == 90: _shot("den_gioco2")
	if f == 100: get_tree().quit()
