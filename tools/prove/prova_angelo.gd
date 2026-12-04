extends Node
# SOLO TEST: l'angelo del purgatorio da vicino (davanti, lato, dietro) e la vista di gioco
var f := 0
var sc
var cam: Camera3D
func _ready():
	sc = load("res://purgatorio3d.tscn").instantiate()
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
	if f == 60: _shot("ang_gioco")
	if f == 62:
		cam = Camera3D.new(); add_child(cam); cam.fov = 45
		for n in sc.find_children("*", "CanvasLayer", true, false): n.visible = false
	if f >= 62:
		var r: Node3D = sc.angel_root
		var c := r.global_transform * Vector3(0, 2.0, 0)
		var eye: Vector3
		if f < 75: eye = r.global_transform * Vector3(0.0, 1.4, 3.2)
		elif f < 88: eye = r.global_transform * Vector3(2.8, 1.5, 1.2)
		elif f < 101: eye = r.global_transform * Vector3(-1.2, 1.9, -2.8)
		else: eye = r.global_transform * Vector3(0.3, 2.3, 0.9)
		cam.look_at_from_position(eye, c if f < 101 else r.global_transform * Vector3(0, 2.25, -0.2))
		cam.make_current()
	if f == 73: _shot("ang_fronte")
	if f == 86: _shot("ang_lato")
	if f == 99: _shot("ang_dietro")
	if f == 112: _shot("ang_volto")
	if f == 115: get_tree().quit()
