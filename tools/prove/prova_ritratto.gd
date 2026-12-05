extends Node3D
const Luc := preload("res://lucifero.gd")
var luc
var f := 0
var out := OS.get_environment("OUT")
var views := [
	[Vector3(0, 4.2, 9.5), Vector3(0, 3.9, 0), 45.0],
	[Vector3(9.5, 4.2, 0), Vector3(0, 3.9, 0), 45.0],
	[Vector3(0, 4.2, -9.5), Vector3(0, 3.9, 0), 45.0],
	[Vector3(6.5, 5.0, 6.5), Vector3(0, 3.9, 0), 45.0],
	[Vector3(0.8, 6.6, 2.6), Vector3(0, 6.45, 0), 40.0],
	[Vector3(2.4, 6.6, 1.2), Vector3(0, 6.45, 0), 40.0],
	[Vector3(0, 4.3, 3.2), Vector3(0, 4.6, 0), 45.0],
	[Vector3(1.6, 1.0, 2.6), Vector3(0, 1.3, 0), 45.0],
]
func _ready():
	var sun := DirectionalLight3D.new(); add_child(sun); sun.rotation_degrees = Vector3(-35, 25, 0); sun.shadow_enabled = true; sun.light_energy = 1.3
	var e := WorldEnvironment.new(); var en := Environment.new(); en.background_mode = Environment.BG_COLOR; en.background_color = Color(0.16, 0.13, 0.13); en.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; en.ambient_light_color = Color(1, 0.9, 0.85); en.ambient_light_energy = 0.55; en.tonemap_mode = Environment.TONE_MAPPER_FILMIC; e.environment = en; add_child(e)
	var fl: Node3D = Forme_floor(); add_child(fl)
	luc = Luc.new()
	add_child(luc)
	var cam := Camera3D.new(); cam.name = "C"; add_child(cam)
func Forme_floor() -> Node3D:
	var m := MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = Vector2(30, 30); m.mesh = pm
	var mt := StandardMaterial3D.new(); mt.albedo_color = Color(0.25, 0.22, 0.2); m.material_override = mt; return m
func _process(_d):
	f += 1
	var cam: Camera3D = $C
	if f >= 20 and f < 20 + views.size() * 3:
		var k := (f - 20) / 3
		var v: Array = views[k]
		if (f - 20) % 3 == 0:
			cam.fov = v[2]
			var hp: Vector3 = luc.head_pos()
			var tg: Vector3 = v[1]
			var ps: Vector3 = v[0]
			if k == 4 or k == 5:
				tg = hp; ps = hp + ps - Vector3(0, 6.45, 0)
			elif k == 6:
				tg = hp - Vector3(0, 1.3, 0); ps = tg + Vector3(0, 0.1, 3.6)
			cam.look_at_from_position(ps, tg)
			if k == 0: print("HEAD ", hp)
		if (f - 20) % 3 == 2:
			get_viewport().get_texture().get_image().save_png(out + "/r_%d.png" % k)
	if f == 20 + views.size() * 3 + 2: get_tree().quit()
