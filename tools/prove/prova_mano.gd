extends Node3D
# vista del vassoio dalla camera del gioco e di lato, per controllare la mano
const Viewmodel := preload("res://viewmodel.gd")
var f := 0
var cams := []
func _ready():
	var env := WorldEnvironment.new(); var e := Environment.new()
	e.background_mode = Environment.BG_COLOR; e.background_color = Color(0.25, 0.2, 0.18)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color(0.6, 0.55, 0.5); e.ambient_light_energy = 0.8
	env.environment = e; add_child(env)
	var l := DirectionalLight3D.new(); l.rotation_degrees = Vector3(-50, 30, 0); l.light_energy = 1.6; add_child(l)
	var cam := Camera3D.new(); cam.fov = 70; add_child(cam); cam.rotation_degrees = Vector3(-22, 0, 0)
	var vm = Viewmodel.new(); cam.add_child(vm)
	cams.append(cam)
	for p in [[Vector3(0.9, -0.2, -0.3), Vector3(0.05, -0.3, -0.5)], [Vector3(0.35, -0.75, 0.1), Vector3(0.1, -0.3, -0.45)], [Vector3(-0.4, 0.15, -0.1), Vector3(0.1, -0.3, -0.45)]]:
		var c := Camera3D.new(); c.fov = 40; add_child(c); c.look_at_from_position(p[0], p[1]); cams.append(c)
func _process(_d):
	f += 1
	var i := (f - 5) / 4
	if f >= 5 and (f - 5) % 4 == 0 and i < cams.size():
		cams[i].make_current()
	if f >= 7 and (f - 7) % 4 == 0 and i < cams.size():
		get_viewport().get_texture().get_image().save_png(OS.get_environment("OUT") + "/mano_%d.png" % i)
	if f > 5 + 4 * cams.size() + 4:
		get_tree().quit()
