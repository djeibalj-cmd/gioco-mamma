extends Node
var f := 0
var sc
var cam: Camera3D
func _ready():
	sc = load("res://patente3d.tscn").instantiate()
	add_child(sc)
func _key(k: int, down: bool):
	var e := InputEventKey.new(); e.keycode = k; e.physical_keycode = k; e.pressed = down; Input.parse_input_event(e)
func _shot(nome: String):
	get_viewport().get_texture().get_image().save_png(OS.get_environment("OUT") + "/" + nome + ".png")
	print("SALVATA ", nome)
func _tieni(i: int, dz: float, x: float = -1.0):
	var o: Dictionary = sc.obstacles[i]
	o["z"] = sc.car.position.z - dz
	(o["node"] as Node3D).position.z = o["z"]
	if x >= 0.0:
		(o["node"] as Node3D).position.x += x - float(o["x"])
		o["x"] = x
func _process(_d):
	f += 1
	if f == 30: _key(KEY_ENTER, true)
	if f == 31: _key(KEY_ENTER, false)
	if f == 40:
		sc.obstacles.clear()
		sc.spawn_deck = ["buca", "semaforo"]
		sc._spawn(); sc._spawn()
	if f > 40:
		_tieni(0, 60.0)
		_tieni(1, 200.0)
	if f == 50:
		cam = Camera3D.new(); add_child(cam); cam.fov = 40
	if f > 50 and cam != null:
		var o: Dictionary = sc.obstacles[0]
		var hz := float(o["z"])
		if f < 80:
			cam.look_at_from_position(Vector3(0.8, 3.6, hz + 5.5), Vector3(1.75, 4.6, hz))
		else:
			cam.look_at_from_position(Vector3(-1.0, 1.4, hz + 20.0), Vector3(1.75, 4.0, hz))
		cam.make_current()
	if f == 55: sc._set_light(sc.obstacles[0], 0)
	if f == 60: _shot("vicino_verde")
	if f == 61: sc._set_light(sc.obstacles[0], 1)
	if f == 66: _shot("vicino_giallo")
	if f == 67: sc._set_light(sc.obstacles[0], 2)
	if f == 72: _shot("vicino_rosso")
	if f == 85: _shot("lontano_rosso")
	if f == 86: sc._set_light(sc.obstacles[0], 0)
	if f == 91: _shot("lontano_verde")
	if f == 92:
		cam.queue_free(); cam = null
		_tieni(1, 13.0, 1.75)
	if f > 92: _tieni(1, 13.0, 1.75); _tieni(0, 300.0)
	if f == 96: _shot("buca_13m")
	if f == 97: get_tree().quit()
