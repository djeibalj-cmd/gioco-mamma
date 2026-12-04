extends Node
var f := 0
func _ready():
	add_child(load("res://cameriere3d.tscn").instantiate())
func _key(k: int, down: bool):
	var e := InputEventKey.new(); e.keycode = k; e.physical_keycode = k; e.pressed = down; Input.parse_input_event(e)
func _process(_d):
	f += 1
	if f == 20: _key(KEY_ENTER, true)
	if f == 21: _key(KEY_ENTER, false)
	if f == 60:
		get_viewport().get_texture().get_image().save_png(OS.get_environment("OUT") + "/cam_braccio.png")
		print("SALVATA")
		get_tree().quit()
