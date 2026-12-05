extends Node3D
const Luc := preload("res://lucifero.gd")
var luc
var f := 0
var out := OS.get_environment("OUT")
func _ready():
	var sun := DirectionalLight3D.new(); add_child(sun); sun.rotation_degrees = Vector3(-40, 30, 0); sun.shadow_enabled = true
	var e := WorldEnvironment.new(); var en := Environment.new(); en.background_mode = Environment.BG_COLOR; en.background_color = Color(0.85, 0.85, 0.88); en.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; en.ambient_light_color = Color(1, 1, 1); en.ambient_light_energy = 0.7; e.environment = en; add_child(e)
	luc = Luc.new()
	add_child(luc)
	var cam := Camera3D.new(); cam.name = "C"; add_child(cam)
func _process(_d):
	f += 1
	var cam: Camera3D = $C
	var views := [Vector3(0, 6.2, 6.5), Vector3(6.5, 6.2, 0), Vector3(0, 6.2, -6.5), Vector3(4.6, 7.5, 4.6)]
	if f == 25: get_tree().quit()
	if f >= 10 and f < 10 + 4 * 3:
		var k := (f - 10) / 3
		if (f - 10) % 3 == 0:
			cam.look_at_from_position(views[k], Vector3(0, 6.0, 0))
		if (f - 10) % 3 == 2:
			get_viewport().get_texture().get_image().save_png(out + "/lucifero_vista_%d.png" % (k + 1))
	if f == 30 and false:
		set_process(false)
		# ferma la posa e toglie particelle/luci (il GLB vuole solo le mesh)
		for n in luc.find_children("*", "CPUParticles3D", true, false):
			n.queue_free()
		await get_tree().process_frame
		var doc := GLTFDocument.new()
		var st := GLTFState.new()
		var err := doc.append_from_scene(luc, st)
		print("APPEND ", err)
		err = doc.write_to_filesystem(st, out + "/lucifero.glb")
		print("WRITE ", err)
		get_tree().quit()
