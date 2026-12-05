extends Node
var L
var f := 0
var out := OS.get_environment("OUT")
var c3: Camera3D
func _ready():
	L = load("res://lucifero3d.tscn").instantiate()
	add_child(L)
	c3 = Camera3D.new()
	c3.fov = 60
	add_child(c3)
func _shot(n):
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [out, n])
	print("SHOT ", n, " carry=", L.carry, " sl=", L.slippers.size(), " st=", L.stamina)
func third(pos, look):
	c3.look_at_from_position(pos, look)
	c3.make_current()
func first():
	L.cam.make_current()
func _process(_d):
	f += 1
	if f == 3:
		L._start()
	if f < 10:
		return
	if L.state == 1:
		L.ansia = 0.0
		L.burn = 0.0
		L.bcool = 99.0
		L.special_t = 99.0
	if f == 70:
		L.yaw = 0.0
		L.pitch = -0.15
		_shot("01_arena")
	if f == 72:
		L.pitch = -0.9
	if f == 75:
		_shot("02_pavimento")
		L.yaw = PI * 0.5
		L.pitch = -0.35
	if f == 78:
		_shot("03_lava")
		L.yaw = 0.0
		L.pitch = 0.05
		L._on_mom_good()
	if f == 88:
		_shot("04_fascio")
	if f == 112:
		_shot("05_ciabatta_terra")
	if f == 114:
		var b: Vector3 = L.bpos
		third(b + Vector3(0, 6.5, 11.0), b + Vector3(0, 5.0, 0))
	if f == 117:
		_shot("06_luc_fronte")
		var b2: Vector3 = L.bpos
		var fw: Vector3 = L.luc.global_transform.basis.z
		var tt: Vector3 = L.luc.tail_tip.global_transform * (L.luc.tail_tip.mesh.get_aabb().get_center())
		third(tt - fw * 2.2 + fw.cross(Vector3.UP) * 1.2 + Vector3(0, 0.3, 0), tt)
	if f == 120:
		_shot("07_luc_dietro")
		third(L.luc.fork_tip() + Vector3(1.8, -0.4, 1.8), L.luc.fork_tip() - Vector3(0, 0.6, 0))
	if f == 121:
		_shot("07b_coda_vicino")
	if f == 123:
		_shot("08_forcone")
		var b3: Vector3 = L.bpos
		var fw3: Vector3 = L.luc.global_transform.basis.z
		third(b3 - fw3 * 5.5 + fw3.cross(Vector3.UP) * 2.5 + Vector3(0, 0.9, 0), b3 - fw3 * 2.4 + Vector3(0, 0.8, 0))
	if f == 126:
		_shot("09_coda")
		first()
		Input.parse_input_event(_k(KEY_SHIFT, true))
		Input.parse_input_event(_k(KEY_W, true))
	if f == 160:
		_shot("10_scatto")
		Input.parse_input_event(_k(KEY_SHIFT, false))
		Input.parse_input_event(_k(KEY_W, false))
		get_tree().quit()
func _k(k, d):
	var e := InputEventKey.new()
	e.keycode = k
	e.physical_keycode = k
	e.pressed = d
	return e
