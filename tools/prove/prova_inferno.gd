extends Node
var f := 0
var sc
func _ready():
	sc = load("res://inferno3d.tscn").instantiate()
	add_child(sc)
func _key(k: int, down: bool):
	var e := InputEventKey.new(); e.keycode = k; e.physical_keycode = k; e.pressed = down; Input.parse_input_event(e)
func _shot(nome: String):
	get_viewport().get_texture().get_image().save_png(OS.get_environment("OUT") + "/" + nome + ".png")
	print("SALVATA ", nome)
func _process(_d):
	f += 1
	if f == 15: _shot("inf_intro")
	if f == 20: _key(KEY_ENTER, true)
	if f == 21: _key(KEY_ENTER, false)
	if f == 110: _shot("inf_telefoni")
	if f == 112: sc.t_play = 29.0
	if f == 150: _shot("inf_polpette")
	if f == 152: sc.t_play = 43.0
	if f == 190: _shot("inf_spunte")
	if f == 192: sc.t_play = 57.0
	if f == 235: _shot("inf_porte")
	if f == 237: sc.t_play = 69.9
	if f == 290: _shot("inf_lucifero")
	if f == 330: _shot("inf_fine")
	if f == 335: get_tree().quit()
