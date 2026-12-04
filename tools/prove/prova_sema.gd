extends Node
var f := 0
var sc
func _ready():
	sc = load("res://patente3d.tscn").instantiate()
	add_child(sc)
func _key(k: int, down: bool):
	var e := InputEventKey.new(); e.keycode = k; e.physical_keycode = k; e.pressed = down; Input.parse_input_event(e)
func _shot(nome: String):
	get_viewport().get_texture().get_image().save_png(OS.get_environment("OUT") + "/" + nome + ".png")
	print("SALVATA ", nome)
func _metti(i: int, dz: float, x: float = -1.0):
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
		for c in sc.obstacles: print("TIPO ", c["kind"], " x=", c["x"])
	if f == 76:
		_metti(0, 45.0); _metti(1, 18.0, 1.75)
		var bn: Node3D = sc.obstacles[1]["node"]
		var mk := MeshInstance3D.new(); var bm := BoxMesh.new(); bm.size = Vector3(0.0, 0.0, 0.0); mk.mesh = bm
		var mm := StandardMaterial3D.new(); mm.albedo_color = Color(1, 0, 1); mm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; mk.material_override = mm
		bn.add_child(mk); mk.position = Vector3(float(sc.obstacles[1]["x"]) - bn.position.x, 1.25, 0)
		var top := Camera3D.new(); add_child(top); top.look_at_from_position(sc.car.global_position + Vector3(6, 14, -6), sc.car.global_position + Vector3(0, 0, -18))
	if f == 78:
		_shot("sema_lontano_verde")
		var bn: Node3D = sc.obstacles[1]["node"]
		print("BUCA gp=", bn.global_position, " vis=", bn.is_visible_in_tree(), " figli=", bn.get_child_count(), " car=", sc.car.global_position, " cam=", get_viewport().get_camera_3d().global_position)
		for c in bn.get_children(): print("  ", c, " ", c.position if c is Node3D else "")
	if f == 79: _metti(1, 30.0, 1.75)
	if f == 81: _shot("buca_30m")
	if f == 82: _metti(1, 13.0, 1.75)
	if f == 84: _shot("buca_13m")
	if f == 85: get_tree().quit()
