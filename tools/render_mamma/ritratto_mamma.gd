extends Node3D
const Ragazza := preload("res://ragazza.gd")
var f := 0
var mm
var cam: Camera3D
var sv: SubViewport
var modi := ["ascolta", "ride", "piange", "sconvolta", "phone"]
var i := 0
func _ready():
	sv = SubViewport.new(); sv.size = Vector2i(1024, 1024); sv.transparent_bg = true;
	sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS; sv.own_world_3d = true; add_child(sv)
	var w := Node3D.new(); sv.add_child(w)
	var env := WorldEnvironment.new(); var e := Environment.new()
	e.background_mode = Environment.BG_CLEAR_COLOR
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color(0.9, 0.9, 1.0); e.ambient_light_energy = 0.25
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC; e.tonemap_exposure = 0.85
	env.environment = e; w.add_child(env)
	var k := DirectionalLight3D.new(); k.light_energy = 1.1; k.light_color = Color(1, 0.95, 0.88); k.shadow_enabled = true
	w.add_child(k); k.global_transform = Transform3D(Basis.looking_at(Vector3(0.6, -0.45, -0.7).normalized(), Vector3.UP), Vector3.ZERO)
	var fl := DirectionalLight3D.new(); fl.light_energy = 0.3; fl.light_color = Color(0.8, 0.85, 1.0)
	w.add_child(fl); fl.global_transform = Transform3D(Basis.looking_at(Vector3(-0.7, -0.1, -0.6).normalized(), Vector3.UP), Vector3.ZERO)
	var r := OmniLight3D.new(); r.light_color = Color(1, 0.75, 0.5); r.light_energy = 2.0; r.omni_range = 3; r.position = Vector3(0.6, 1.8, -0.7); w.add_child(r)
	mm = Ragazza.new(); mm.variant = "mamma"; mm.modello = "mamma"; mm.modello_piedi = true
	w.add_child(mm); mm.look_target = Vector3(0, 1.48, 1.5)
	cam = Camera3D.new(); w.add_child(cam); cam.fov = 30
	cam.look_at_from_position(Vector3(0.1, 1.55, 1.3), Vector3(0, 1.45, 0)); cam.current = true
func _process(_d):
	f += 1
	if f % 30 == 1 and i < modi.size():
		mm.set_mode(modi[i])
	if f % 30 == 28:
		print("save ", f); sv.get_texture().get_image().save_png(OS.get_environment("SHOT_DIR") + "/r_%s.png" % modi[i])
		i += 1
		if i >= modi.size(): get_tree().quit()
