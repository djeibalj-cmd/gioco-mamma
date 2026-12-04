extends Node
var h
var f := 0
var out := OS.get_environment("OUT")
var cam: Camera3D
func _ready():
	h = load("res://home3d.tscn").instantiate()
	add_child(h)
func _shot(n):
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [out, n])
func _process(_d):
	f += 1
	if f == 3:
		h._set_scene(true)
		h.menu_root.visible = false
		h.levels_root.visible = false
		h.fade.color.a = 0.0
		h.page_idx = int(OS.get_environment("PAGE"))
		h._update_page_ui()
		h.levels_root.visible = false
	if f == 40:
		cam = Camera3D.new(); add_child(cam); cam.fov = 30
	if f >= 40:
		var info: Dictionary = h.spoilers[h.page_idx - 1]
		var son = info["son"]
		var p: Vector3 = son.shoulder_top_global(1)
		var bx: Vector3 = son.global_transform.basis.x
		var bz: Vector3 = son.global_transform.basis.z
		var eye: Vector3
		if f < 50: eye = p + bz * 0.7 + Vector3(0, 0.1, 0)
		elif f < 60: eye = p + bx * 0.5 + bz * 0.25 + Vector3(0, 0.05, 0)
		else: eye = p - bz * 0.5 + bx * 0.25 + Vector3(0, 0.35, 0)
		cam.look_at_from_position(eye, p)
		cam.make_current()
	if f == 48: _shot("spalla_fronte")
	if f == 58: _shot("spalla_lato")
	if f == 68: _shot("spalla_dietro")
	if f >= 70: get_tree().quit()
