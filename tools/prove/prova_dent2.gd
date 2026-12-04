extends Node
# SOLO TEST: livello del dentista, vista del paziente e tre viste esterne (corpi interi, mani sugli attrezzi)
var f := 0
var sc
var cam: Camera3D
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
	if f == 20: _key(KEY_ENTER, true)
	if f == 21: _key(KEY_ENTER, false)
	if f == 70: _shot("dent_paziente")
	if f == 72:
		cam = Camera3D.new(); add_child(cam); cam.fov = 60
	if f >= 72:
		if f < 85: cam.look_at_from_position(Vector3(1.9, 1.3, 1.4), Vector3(0, 0.9, -0.7))
		elif f < 98: cam.look_at_from_position(Vector3(-1.9, 1.4, 1.2), Vector3(0, 0.9, -0.7))
		elif f < 111: cam.look_at_from_position(Vector3(0.1, 1.6, -2.6), Vector3(0, 0.9, -0.6))
		else: cam.look_at_from_position(Vector3(0.05, 1.45, 0.3), Vector3(0.15, 1.1, -0.6))
		cam.make_current()
	if f == 83: _shot("dent_lato_dx")
	if f == 96: _shot("dent_lato_sx")
	if f == 109: _shot("dent_fronte")
	if f == 122: _shot("dent_mano")
	if f == 125: get_tree().quit()
